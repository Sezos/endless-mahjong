"""Google Play helper for Endless Mahjong: Big Tiles Android releases (Android Publisher API v3).

Credentials: ~/.config/groveduel/play-service-account.json (never printed). Version codes are also recorded in
~/.config/endless-mahjong/android-version-code so builds made before credentials existed never collide.

  tools/python.sh tools/play.py next-code
  tools/python.sh tools/play.py record-code <code>
  tools/python.sh tools/play.py upload <aab> --track internal --status draft|completed --version 0.6.0 --notes "..."
      (--notes "@docs/store/play" sends every language's release_notes.txt instead of one English text)
  tools/python.sh tools/play.py listing --store docs/store/play --images Builds/store/play
                                          texts (every language folder), icon, feature graphic and phone screenshots (each
                                          language's from phone/<locale>/ when there), replaced
  tools/python.sh tools/play.py promote <code> --track production --status draft|completed --version 1.0.0 --notes "..."
                                          put an uploaded version code on a track without uploading again
  tools/python.sh tools/play.py premium   create or update the one-time product endlessmahjong.premium ($5.99, every
                                          region priced by Play's conversion) and activate it; needs an uploaded bundle
                                          that declares the billing permission
"""
import argparse, json, os, sys, time, urllib.error, urllib.parse, urllib.request
import jwtlite

PACKAGE = "dev.badral.endlessmahjong"
API = "https://androidpublisher.googleapis.com/androidpublisher/v3/applications/" + PACKAGE
UPLOAD = "https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/" + PACKAGE
SCOPE = "https://www.googleapis.com/auth/androidpublisher"
CONFIG = os.environ.get("EM_CONFIG", os.path.expanduser("~/.config/endless-mahjong"))
# The groveduel-uploader service account is shared across Badral's apps; Play Console grants it per app.
CREDENTIALS = os.environ.get("EM_PLAY_CREDENTIALS", os.path.expanduser("~/.config/groveduel/play-service-account.json"))
LOCAL_CODE = os.path.join(CONFIG, "android-version-code")
NOTES_LIMIT = 500
STATUSES = ("draft", "completed")
def store_locales(store_dir):
    """Every language folder in the Play store text (en-US first launch; de-DE, fr-FR, ... as UA expands)."""
    return sorted(name for name in os.listdir(store_dir)
                  if os.path.isfile(os.path.join(store_dir, name, "title.txt")))
IMAGE_UPLOADS = (("icon", "icon.png"), ("featureGraphic", "feature.png"))


class TransientError(Exception):
    """Network trouble, throttling or a 5xx: safe to retry."""


class PlayError(Exception):
    """Google Play refused the request."""


class MissingCredentials(Exception):
    """No usable service account JSON."""


def load_credentials(path=CREDENTIALS):
    if not os.path.exists(path):
        raise MissingCredentials("no Play service account at %s" % path)
    with open(path) as handle:
        info = json.load(handle)
    for key in ("client_email", "private_key", "private_key_id", "token_uri"):
        if not info.get(key):
            raise MissingCredentials("%s missing from %s" % (key, path))
    return info


def assertion(info, now):
    return jwtlite.encode({"iss": info["client_email"], "scope": SCOPE, "aud": info["token_uri"],
                           "iat": int(now), "exp": int(now) + 3600},
                          info["private_key"], "RS256", {"kid": info["private_key_id"]})


class Api:
    """Access tokens live 3600 s; renewed after 3000 s."""
    RENEW_AFTER = 3000

    def __init__(self, info, opener=urllib.request.urlopen):
        self.info, self.opener = info, opener
        self._token, self._signed_at = None, None

    def _exchange(self, signed):
        body = urllib.parse.urlencode({"grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer", "assertion": signed}).encode()
        req = urllib.request.Request(self.info["token_uri"], data=body, method="POST")
        req.add_header("Content-Type", "application/x-www-form-urlencoded")
        return self._send(req, "token")["access_token"]

    def token(self):
        now = time.time()
        if self._token is None or now - self._signed_at >= self.RENEW_AFTER:
            self._token = self._exchange(assertion(self.info, now))
            self._signed_at = now
        return self._token

    def _send(self, req, label, timeout=120):
        try:
            with self.opener(req, timeout=timeout) as response:
                text = response.read().decode()
                return json.loads(text) if text else {}
        except urllib.error.HTTPError as error:
            if error.code >= 500 or error.code == 429:
                raise TransientError("%s: HTTP %s" % (label, error.code))
            detail = error.read().decode()[:400] if error.fp else ""
            raise PlayError("%s: HTTP %s %s" % (label, error.code, detail))
        except (urllib.error.URLError, TimeoutError, ConnectionError) as error:
            raise TransientError("%s: %s" % (label, error))

    def request(self, method, url, body=None, data=None, content_type="application/json", timeout=120):
        payload = data if data is not None else (json.dumps(body).encode() if body is not None else None)
        req = urllib.request.Request(url, method=method, data=payload)
        req.add_header("Authorization", "Bearer " + self.token())
        req.add_header("Content-Type", content_type)
        return self._send(req, "%s %s" % (method, url.split(PACKAGE)[-1]), timeout)

    def call(self, method, path, body=None):
        return self.request(method, API + path, body=body)


def next_version_code(bundles, local):
    return max([int(b["versionCode"]) for b in bundles] + [int(local), 0]) + 1


def read_local_code(path=LOCAL_CODE):
    try:
        with open(path) as handle:
            return int(handle.read().strip())
    except (OSError, ValueError):
        return 0


def write_local_code(code, path=LOCAL_CODE):
    code = max(int(code), read_local_code(path))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as handle:
        handle.write(str(code))
    os.chmod(path, 0o600)


def track_body(track, version_name, code, status, notes):
    """notes: English text, or {language: text} (what store_notes reads)."""
    if status not in STATUSES:
        raise ValueError("status must be one of %s" % ", ".join(STATUSES))
    by_language = notes if isinstance(notes, dict) else {"en-US": notes}
    release_notes = [{"language": language, "text": by_language[language][:NOTES_LIMIT]} for language in sorted(by_language)]
    return {"track": track, "releases": [{"name": "%s (%d)" % (version_name, code), "versionCodes": [str(code)],
                                          "status": status, "releaseNotes": release_notes}]}


def store_notes(folder):
    """{language: text} from <folder>/<language>/release_notes.txt, one entry per language folder that has one."""
    notes = {}
    for language in sorted(os.listdir(folder)):
        path = os.path.join(folder, language, "release_notes.txt")
        if os.path.isfile(path):
            with open(path, encoding="utf-8") as handle:
                notes[language] = handle.read().strip()
    if not notes:
        raise ValueError("no release_notes.txt under %s" % folder)
    return notes


def resolve_notes(notes):
    """--notes "@<folder>" reads every language's release_notes.txt from that folder; anything else is English text."""
    return store_notes(notes[1:]) if notes.startswith("@") else notes


def play_bundles(api):
    edit = api.call("POST", "/edits", {})["id"]
    try:
        return api.call("GET", "/edits/%s/bundles" % edit).get("bundles", [])
    finally:
        try:
            api.call("DELETE", "/edits/%s" % edit)
        except (PlayError, TransientError):
            pass


def upload_timeout(size_bytes):
    """Seconds for the single-request upload: at least 15 minutes, or 50 KB/s for big bundles on slow links."""
    return max(900, int(size_bytes / 50000))


def upload(api, aab_path, track, status, version_name, notes):
    edit = api.call("POST", "/edits", {})["id"]
    try:
        with open(aab_path, "rb") as handle:
            data = handle.read()
        bundle = api.request("POST", UPLOAD + "/edits/%s/bundles?uploadType=media" % edit, data=data,
                             content_type="application/octet-stream", timeout=upload_timeout(len(data)))
        code = int(bundle["versionCode"])
        api.call("PUT", "/edits/%s/tracks/%s" % (edit, track), track_body(track, version_name, code, status, notes))
        api.call("POST", "/edits/%s:commit" % edit)
        return code
    except Exception:
        try:
            api.call("DELETE", "/edits/%s" % edit)
        except Exception:
            pass
        raise


def listing_bodies(store_dir):
    bodies = {}
    for locale in store_locales(store_dir):
        def text(name):
            with open(os.path.join(store_dir, locale, name + ".txt"), encoding="utf-8") as handle:
                return handle.read().strip()
        bodies[locale] = {"language": locale, "title": text("title"), "shortDescription": text("short_description"),
                          "fullDescription": text("full_description")}
    return bodies


def update_listing(api, store_dir, images_dir):
    """Texts for both locales, then icon, feature graphic and phone screenshots (each replaced), in one edit."""
    edit = api.call("POST", "/edits", {})["id"]
    done = []
    try:
        # App-wide contact details (store_dir/details.json): the developer email must match the ad network account.
        details_path = os.path.join(store_dir, "details.json")
        if os.path.exists(details_path):
            with open(details_path, encoding="utf-8") as handle:
                api.call("PUT", "/edits/%s/details" % edit, json.load(handle))
        for locale, listing in listing_bodies(store_dir).items():
            api.call("PUT", "/edits/%s/listings/%s" % (edit, locale), listing)
            for image_type, name in IMAGE_UPLOADS:
                api.request("DELETE", API + "/edits/%s/listings/%s/%s" % (edit, locale, image_type))
                with open(os.path.join(images_dir, name), "rb") as handle:
                    api.request("POST", UPLOAD + "/edits/%s/listings/%s/%s?uploadType=media" % (edit, locale, image_type),
                                data=handle.read(), content_type="image/png")
            api.request("DELETE", API + "/edits/%s/listings/%s/phoneScreenshots" % (edit, locale))
            # Each language's own captioned set in phone/<locale>/, else the one set in phone/ for both.
            phone = os.path.join(images_dir, "phone", locale)
            if not os.path.isdir(phone):
                phone = os.path.join(images_dir, "phone")
            for name in sorted(n for n in os.listdir(phone) if n.endswith(".png")):
                with open(os.path.join(phone, name), "rb") as handle:
                    api.request("POST", UPLOAD + "/edits/%s/listings/%s/phoneScreenshots?uploadType=media" % (edit, locale),
                                data=handle.read(), content_type="image/png")
            # Tablet galleries (7" and 10"): the same set from tablet/ when present; older players often use tablets.
            tablet = os.path.join(images_dir, "tablet")
            if os.path.isdir(tablet):
                for kind in ("sevenInchScreenshots", "tenInchScreenshots"):
                    api.request("DELETE", API + "/edits/%s/listings/%s/%s" % (edit, locale, kind))
                    for name in sorted(n for n in os.listdir(tablet) if n.endswith(".png")):
                        with open(os.path.join(tablet, name), "rb") as handle:
                            api.request("POST", UPLOAD + "/edits/%s/listings/%s/%s?uploadType=media" % (edit, locale, kind),
                                        data=handle.read(), content_type="image/png")
            done.append(locale)
        api.call("POST", "/edits/%s:commit" % edit)
        return done
    except Exception:
        try:
            api.call("DELETE", "/edits/%s" % edit)
        except Exception:
            pass
        raise


def require_public_consent(track, status, public):
    """A completed production release publishes the app to everyone: only with --public (Badral's word, recorded in STATUS)."""
    if track == "production" and status == "completed" and not public:
        raise PlayError("a completed production release publishes the app to everyone; pass --public only on Badral's word")


def promote(api, track, code, status, version_name, notes, public=False):
    """Puts an already uploaded version code on a track (e.g. a production draft, then completed) without uploading again."""
    require_public_consent(track, status, public)
    edit = api.call("POST", "/edits", {})["id"]
    try:
        api.call("PUT", "/edits/%s/tracks/%s" % (edit, track), track_body(track, version_name, code, status, notes))
        api.call("POST", "/edits/%s:commit" % edit)
    except Exception:
        try:
            api.call("DELETE", "/edits/%s" % edit)
        except Exception:
            pass
        raise


PREMIUM_ID = "endlessmahjong.premium"
PREMIUM_USD = "5.99"
PREMIUM_LISTINGS = [{"languageCode": code, "title": "Premium", "description": text} for code, text in (
    ("en-US", "No ads between boards, every theme, and an extra hint on every board."),
    ("de-DE", "Keine Werbung zwischen den Brettern, alle Themen und ein zusätzlicher Tipp auf jedem Brett."),
    ("fr-FR", "Pas de publicité entre les plateaux, tous les thèmes et un indice en plus sur chaque plateau."),
    ("es-ES", "Sin anuncios entre tableros, todos los temas y una pista extra en cada tablero."),
    ("pt-BR", "Sem anúncios entre os tabuleiros, todos os temas e uma dica extra em cada tabuleiro."))]


def money(usd):
    """'5.99' -> Play's Money {currencyCode, units, nanos}."""
    whole, _, cents = usd.partition(".")
    return {"currencyCode": "USD", "units": whole, "nanos": int((cents + "000000000")[:9])}


def premium(api, product_id=PREMIUM_ID, usd=PREMIUM_USD, listings=PREMIUM_LISTINGS):
    """Creates or updates the one-time product with a price in every region Play converts to, then activates its
    purchase option. Uses the monetization.onetimeproducts API (the old inappproducts API refuses new apps)."""
    converted = api.call("POST", "/pricing:convertRegionPrices", {"price": money(usd)})
    regions = converted.get("convertedRegionPrices") or {}
    if not regions:
        raise PlayError("Play converted %s USD to no regions" % usd)
    version = (converted.get("regionVersion") or {}).get("version")
    if not version:
        raise PlayError("Play's price conversion gave no regions version")
    configs = [{"regionCode": code, "price": value["price"], "availability": "AVAILABLE"} for code, value in sorted(regions.items())]
    body = {"packageName": PACKAGE, "productId": product_id, "listings": listings,
            "purchaseOptions": [{"purchaseOptionId": "buy", "buyOption": {"legacyCompatible": True},
                                 "regionalPricingAndAvailabilityConfigs": configs}]}
    query = urllib.parse.urlencode({"allowMissing": "true", "regionsVersion.version": version, "updateMask": "listings,purchaseOptions"})
    api.call("PATCH", "/onetimeproducts/%s?%s" % (product_id, query), body)
    api.call("POST", "/onetimeproducts/%s/purchaseOptions:batchUpdateStates" % product_id, {"requests": [
        {"activatePurchaseOptionRequest": {"packageName": PACKAGE, "productId": product_id, "purchaseOptionId": "buy"}}]})
    return len(configs)


def main(argv):
    parser = argparse.ArgumentParser(prog="play.py")
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("next-code")
    record = sub.add_parser("record-code"); record.add_argument("code", type=int)
    up = sub.add_parser("upload")
    up.add_argument("aab"); up.add_argument("--track", default="internal")
    up.add_argument("--status", default="draft", choices=STATUSES)
    up.add_argument("--version", required=True); up.add_argument("--notes", required=True)
    up.add_argument("--expect-code", type=int, help="version code in the AAB; lets a retry recognise an upload that already landed")
    up.add_argument("--public", action="store_true", help="allow a completed production release (publishes to everyone)")
    lst = sub.add_parser("listing"); lst.add_argument("--store", required=True); lst.add_argument("--images", required=True)
    pro = sub.add_parser("promote"); pro.add_argument("code", type=int); pro.add_argument("--track", required=True)
    pro.add_argument("--status", default="draft", choices=STATUSES)
    pro.add_argument("--version", required=True); pro.add_argument("--notes", required=True)
    pro.add_argument("--public", action="store_true", help="allow a completed production release (publishes to everyone)")
    sub.add_parser("premium")
    args = parser.parse_args(argv)
    if args.command == "record-code":
        write_local_code(args.code); return 0
    if args.command == "next-code":
        print(next_code()); return 0
    try:
        api = Api(load_credentials())
    except MissingCredentials as error:
        print(error, file=sys.stderr); return 3
    if args.command == "listing":
        print("listing updated: " + ", ".join(update_listing(api, args.store, args.images))); return 0
    if args.command == "premium":
        print("%s active in %d regions" % (PREMIUM_ID, premium(api))); return 0
    if args.command == "promote":
        promote(api, args.track, args.code, args.status, args.version, resolve_notes(args.notes), public=args.public)
        print("promoted %d to %s/%s" % (args.code, args.track, args.status)); return 0
    require_public_consent(args.track, args.status, args.public)
    try:
        code = upload_with_retries(api, args)
    except PlayError as error:
        if "HTTP 404" in str(error):
            print(FIRST_UPLOAD_HINT, file=sys.stderr); return 7
        raise
    if code is None:
        return 6
    write_local_code(code)
    print(code); return 0


FIRST_UPLOAD_HINT = ("Google Play does not know %s yet. Upload the first AAB by hand once: Play Console -> Endless Mahjong: Big Tiles -> "
                     "Testing -> Internal testing -> Create new release. Later builds upload automatically." % PACKAGE)


def next_code(credentials=CREDENTIALS):
    """Next version code; falls back to the local record when Play cannot be asked (no key, app not uploaded yet,
    permissions still propagating, network trouble), so builds never stop on it."""
    try:
        bundles = play_bundles(Api(load_credentials(credentials)))
    except MissingCredentials as error:
        print("%s; using the local record only" % error, file=sys.stderr); bundles = []
    except PlayError as error:
        hint = " (%s)" % FIRST_UPLOAD_HINT if "HTTP 404" in str(error) else ""
        print("Google Play refused the version check: %s; using the local record only%s" % (error, hint), file=sys.stderr)
        bundles = []
    except TransientError as error:
        print("Google Play unreachable: %s; using the local record only" % error, file=sys.stderr); bundles = []
    return next_version_code(bundles, read_local_code())


def upload_with_retries(api, args, attempts=3, pause=30):
    for attempt in range(attempts):
        try:
            return upload(api, args.aab, args.track, args.status, args.version, resolve_notes(args.notes))
        except TransientError as error:
            print("transient: %s (attempt %d/%d)" % (error, attempt + 1, attempts), file=sys.stderr)
            # A timeout can hide a commit that actually happened; don't upload the same code twice.
            if args.expect_code:
                try:
                    if any(int(b["versionCode"]) == args.expect_code for b in play_bundles(api)):
                        print("version code %d is already on Google Play; treating the upload as done" % args.expect_code, file=sys.stderr)
                        return args.expect_code
                except (PlayError, TransientError):
                    pass
            if attempt + 1 < attempts:
                time.sleep(pause)
    return None


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv[1:]))
    except PlayError as error:
        sys.exit("Google Play: %s" % error)
    except TransientError as error:
        sys.exit("Google Play is unreachable or busy (%s); run the same command again" % error)
