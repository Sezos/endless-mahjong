"""App Store listing for Endless Mahjong: Big Tiles, from docs/store/app-store/.

  tools/python.sh tools/asc.py store apply [--dry-run]     name, category, age rating, rights, version, text, review, price, availability
  tools/python.sh tools/asc.py store screenshots <dir>     <dir>/iphone/*.png (2796x1290), <dir>/ipad/*.png (2732x2048), replacing the sets
  tools/python.sh tools/asc.py store attach <build>        attach a VALID build to the editable version
  tools/python.sh tools/asc.py store locales [--dry-run]   name, subtitle and version text in every other language folder
  tools/python.sh tools/asc.py store check                 list what submission still needs (exit 1 if anything)
  tools/python.sh tools/asc.py store submit --privacy-confirmed
                                                           submit for review; only after STATUS records Badral's "privacy published"

Everything is read and validated before the first write, so a refusal never half-applies; re-running converges.
Review contact details come from ~/.config/endless-mahjong/review-contact.env and are never printed.
"""
import glob, hashlib, json, os, re, struct, sys, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STORE = os.path.join(ROOT, "docs", "store", "app-store")
CONTACT = os.path.expanduser("~/.config/endless-mahjong/review-contact.env")
CONTACT_KEYS = ("REVIEW_FIRST_NAME", "REVIEW_LAST_NAME", "REVIEW_PHONE", "REVIEW_EMAIL")
EDITABLE = ("PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY")
DISPLAY_TYPES = {"iphone": ("APP_IPHONE_67", (2796, 1290)), "ipad": ("APP_IPAD_PRO_3GEN_129", (2732, 2048))}
MIN_SHOTS = 3
# Answered in app-store.json so every question Apple returns is covered, but never sent or compared: Apple refuses
# ageRatingOverride once ageRatingOverrideV2 is set.
DEPRECATED_AGE_ATTRIBUTES = ("ageRatingOverride",)


class StoreError(Exception):
    """The store record cannot take this change; the message is safe to print (no personal data)."""


def load_listing(store=STORE):
    with open(os.path.join(store, "app-store.json"), encoding="utf-8") as handle:
        listing = json.load(handle)
    for key in ("description", "keywords", "promotional_text", "review_notes"):
        with open(os.path.join(store, "en-US", key + ".txt"), encoding="utf-8") as handle:
            listing[key] = handle.read().strip()
    return listing


def load_contact(path=CONTACT):
    """The four review contact fields, None when Badral has not written the file yet."""
    if not os.path.exists(path):
        return None
    if os.stat(path).st_mode & 0o077:
        raise StoreError("review contact file is readable by others: run chmod 600 %s" % path)
    values = {}
    with open(path, encoding="utf-8") as handle:
        for line in handle:
            if "=" in line and not line.lstrip().startswith("#"):
                key, value = line.strip().split("=", 1)
                values[key.strip()] = value.strip().strip('"')
    missing = [key for key in CONTACT_KEYS if not values.get(key)]
    if missing:
        raise StoreError("review contact file lacks %s" % ", ".join(missing))
    return {key: values[key] for key in CONTACT_KEYS}


def redact_text(text, secrets):
    """Hides each secret as given, case-insensitively, and phone-like values also with their spacing removed."""
    for secret in secrets:
        if not secret:
            continue
        # The value as given always; its spaceless and digits-only forms (how Apple may echo a phone) when long enough.
        derived = {v for v in (secret.replace(" ", ""), re.sub(r"[^\d]", "", secret)) if len(v) >= 4}
        for variant in sorted(derived | {secret}, key=len, reverse=True):
            text = re.sub(re.escape(variant), "***", text, flags=re.IGNORECASE)
    return text


def request(api, method, path, body=None, redact=()):
    status, payload = api.try_call(method, path, body)
    if status >= 400:
        detail = payload if isinstance(payload, str) else json.dumps(payload)
        # Redact the whole text first, then shorten it, so no secret survives cut in half.
        detail = redact_text(detail, redact)
        raise StoreError("%s %s: HTTP %s %s" % (method, path.split("?")[0], status, detail[:400]))
    return payload


def found(api, path):
    """A GET that treats 404 or empty data as 'not there yet'."""
    status, payload = api.try_call("GET", path)
    if status == 404:
        return None
    if status >= 400:
        raise StoreError("GET %s: HTTP %s" % (path.split("?")[0], status))
    return payload.get("data") if isinstance(payload, dict) else None


def price_is_free(api, schedule_id):
    """True when the schedule's manual prices are all free, False when any costs money, None when it holds no price."""
    path = "/appPriceSchedules/%s/manualPrices?include=appPricePoint&fields[appPricePoints]=customerPrice&limit=50" % schedule_id
    status, payload = api.try_call("GET", path)
    if status == 404:  # a brand-new record: the schedule exists but holds no prices yet
        return None
    if status >= 400:
        raise StoreError("GET %s: HTTP %s" % (path.split("?")[0], status))
    points = [p for p in payload.get("included", []) if p.get("type") == "appPricePoints"]
    if not payload.get("data") or not points:
        return None
    return all(float(p["attributes"].get("customerPrice") or 0) == 0.0 for p in points)


def excluded_on_sale(api, availability_id, excluded):
    """The excluded territories that are nevertheless available."""
    rows = request(api, "GET", "/v2/appAvailabilities/%s/territoryAvailabilities?include=territory&limit=200" % availability_id).get("data", [])
    return sorted((r.get("relationships", {}).get("territory", {}).get("data") or {}).get("id") for r in rows
                  if r.get("attributes", {}).get("available")
                  and (r.get("relationships", {}).get("territory", {}).get("data") or {}).get("id") in excluded)


def state_of(resource, *keys):
    attributes = resource.get("attributes", {})
    for key in keys:
        if attributes.get(key):
            return attributes[key]
    return None


def app_info(api, app):
    infos = request(api, "GET", "/apps/%s/appInfos" % app).get("data", [])
    for info in infos:
        if state_of(info, "state", "appStoreState") in EDITABLE:
            return info
    raise StoreError("no editable app info (states: %s)" % ", ".join(str(state_of(i, "state", "appStoreState")) for i in infos))


def editable_version(api, app):
    versions = request(api, "GET", "/apps/%s/appStoreVersions?filter[platform]=IOS&limit=10" % app).get("data", [])
    for version in versions:
        if state_of(version, "appVersionState", "appStoreState") in EDITABLE:
            return version
    raise StoreError("no editable iOS version (states: %s); wait for review to finish or reject the submission first" %
                     ", ".join(str(state_of(v, "appVersionState", "appStoreState")) for v in versions))


def locale_record(api, path):
    records = request(api, "GET", path).get("data", [])
    english = [r for r in records if r["attributes"].get("locale") == "en-US"]
    if not english:
        raise StoreError("no en-US localization at %s" % path)
    return english[0]


def en_us_version_localization(api, version_id):
    return locale_record(api, "/appStoreVersions/%s/appStoreVersionLocalizations" % version_id)


LOCALE_TEXTS = ("name", "subtitle", "description", "keywords", "promotional_text")


def load_locales(store=STORE):
    """{locale: texts} for every language folder besides en-US that has a name (en-US is set by apply)."""
    result = {}
    for locale in sorted(os.listdir(store)):
        folder = os.path.join(store, locale)
        if locale == "en-US" or not os.path.isfile(os.path.join(folder, "name.txt")):
            continue
        texts = {}
        for key in LOCALE_TEXTS:
            with open(os.path.join(folder, key + ".txt"), encoding="utf-8") as handle:
                texts[key] = handle.read().strip()
        result[locale] = texts
    return result


def apply_locales(api, app, listing, locales, dry_run=False):
    """Creates or updates each language's name/subtitle and version text; screenshots fall back to en-US.
    What's New is left out: Apple does not take it on a first version."""
    info = app_info(api, app)
    version = editable_version(api, app)
    info_path = "/appInfos/%s/appInfoLocalizations" % info["id"]
    version_path = "/appStoreVersions/%s/appStoreVersionLocalizations" % version["id"]
    changes = []

    def put(kind, path, parent_key, parent_kind, parent_id, attributes_for):
        # Read fresh each time: creating an app info language makes Apple add that language's version record too.
        have = {r["attributes"].get("locale"): r["id"] for r in request(api, "GET", path).get("data", [])}
        for locale, texts in locales.items():
            existing, attributes = have.get(locale), attributes_for(texts)
            if dry_run:
                pass
            elif existing:
                request(api, "PATCH", "/%s/%s" % (kind, existing), body(kind, existing, attributes))
            else:
                request(api, "POST", "/" + kind, body(kind, attributes=dict(attributes, locale=locale),
                                                      relationships={parent_key: link(parent_kind, parent_id)}))
            changes.append("%s %s %s" % (locale, "updated" if existing else "created", kind))

    put("appInfoLocalizations", info_path, "appInfo", "appInfos", info["id"],
        lambda t: {"name": t["name"], "subtitle": t["subtitle"], "privacyPolicyUrl": listing["privacy_url"]})
    put("appStoreVersionLocalizations", version_path, "appStoreVersion", "appStoreVersions", version["id"],
        lambda t: {"description": t["description"], "keywords": t["keywords"], "promotionalText": t["promotional_text"],
                   "supportUrl": listing["support_url"], "marketingUrl": listing["marketing_url"]})
    return changes


def body(kind, rid=None, attributes=None, relationships=None):
    data = {"type": kind}
    if rid:
        data["id"] = rid
    if attributes is not None:
        data["attributes"] = attributes
    if relationships:
        data["relationships"] = relationships
    return {"data": data}


def link(kind, rid):
    return {"data": {"type": kind, "id": rid}}


def apply(api, app, listing, contact, dry_run=False):
    """Sets the whole listing; returns one line per change made (or, with dry_run, that would be made)."""
    changes = []

    def write(label, method, path, payload, redact=()):
        result = None if dry_run else request(api, method, path, payload, redact)
        changes.append(label)  # only after it worked, so a refused name is not reported as set
        return result

    info = app_info(api, app)
    info_loc = locale_record(api, "/appInfos/%s/appInfoLocalizations" % info["id"])
    declaration = request(api, "GET", "/appInfos/%s/ageRatingDeclaration" % info["id"])["data"]
    asked, answered = set(declaration["attributes"]), set(listing["age_rating"])
    if asked - answered:
        raise StoreError("age rating: answer %s in app-store.json" % ", ".join(sorted(asked - answered)))
    if answered - asked:
        raise StoreError("age rating: Apple does not ask %s" % ", ".join(sorted(answered - asked)))
    version = editable_version(api, app)
    version_loc = en_us_version_localization(api, version["id"])
    review = found(api, "/appStoreVersions/%s/appStoreReviewDetail" % version["id"])
    price = found(api, "/apps/%s/appPriceSchedule" % app)
    # App Store Connect can hold a schedule with no prices at all (every territory then reads CANNOT_SELL).
    price_free = price_is_free(api, price["id"]) if price else None
    availability = found(api, "/apps/%s/appAvailabilityV2" % app)

    names = {"subtitle": listing["subtitle"], "privacyPolicyUrl": listing["privacy_url"]}
    try:
        write("name %s, subtitle, privacy URL" % listing["name"], "PATCH", "/appInfoLocalizations/%s" % info_loc["id"],
              body("appInfoLocalizations", info_loc["id"], dict(names, name=listing["name"])))
    except StoreError as error:
        text = str(error)
        taken = "HTTP 409" in text and ("already" in text.lower() or "DUPLICATE" in text)
        if not taken or not listing.get("name_fallback"):
            raise
        write("name taken; used %s" % listing["name_fallback"], "PATCH", "/appInfoLocalizations/%s" % info_loc["id"],
              body("appInfoLocalizations", info_loc["id"], dict(names, name=listing["name_fallback"])))
    sub = listing["subcategories"]
    write("category %s (%s)" % (listing["primary_category"], ", ".join(sub)), "PATCH", "/appInfos/%s" % info["id"],
          body("appInfos", info["id"], relationships={
              "primaryCategory": link("appCategories", listing["primary_category"]),
              "primarySubcategoryOne": link("appCategories", sub[0]),
              "primarySubcategoryTwo": link("appCategories", sub[1])}))
    write("age rating (%d answers)" % len(answered), "PATCH", "/ageRatingDeclarations/%s" % declaration["id"],
          body("ageRatingDeclarations", declaration["id"],
               {k: v for k, v in listing["age_rating"].items() if k not in DEPRECATED_AGE_ATTRIBUTES}))
    write("content rights %s" % listing["content_rights"], "PATCH", "/apps/%s" % app,
          body("apps", app, {"contentRightsDeclaration": listing["content_rights"]}))
    write("version %s, copyright, release %s" % (listing["version"], listing["release_type"]), "PATCH",
          "/appStoreVersions/%s" % version["id"],
          body("appStoreVersions", version["id"], {"versionString": listing["version"], "copyright": listing["copyright"],
                                                   "releaseType": listing["release_type"]}))
    write("description, keywords, promotional text, URLs", "PATCH", "/appStoreVersionLocalizations/%s" % version_loc["id"],
          body("appStoreVersionLocalizations", version_loc["id"], {
              "description": listing["description"], "keywords": listing["keywords"],
              "promotionalText": listing["promotional_text"], "supportUrl": listing["support_url"],
              "marketingUrl": listing["marketing_url"]}))

    detail = {"notes": listing["review_notes"], "demoAccountRequired": False}
    secrets = ()
    if contact:
        detail.update({"contactFirstName": contact["REVIEW_FIRST_NAME"], "contactLastName": contact["REVIEW_LAST_NAME"],
                       "contactPhone": contact["REVIEW_PHONE"], "contactEmail": contact["REVIEW_EMAIL"]})
        secrets = tuple(contact.values())
    label = "review notes" + (" and contact" if contact else " (no contact file yet)")
    if review and not contact:
        # Apple refuses to update a review record without the contact fields; its notes wait for the contact file.
        changes.append("review record waits for the contact file")
    elif review:
        write(label, "PATCH", "/appStoreReviewDetails/%s" % review["id"], body("appStoreReviewDetails", review["id"], detail), secrets)
    else:
        write(label, "POST", "/appStoreReviewDetails",
              body("appStoreReviewDetails", attributes=detail, relationships={"appStoreVersion": link("appStoreVersions", version["id"])}),
              secrets)

    if price_free is not True:
        points = request(api, "GET", "/apps/%s/appPricePoints?filter[territory]=USA&limit=200" % app).get("data", [])
        free = [p for p in points if float(p["attributes"].get("customerPrice") or 0) == 0.0]
        if not free:
            raise StoreError("no free price point for USA")
        write("price: free", "POST", "/appPriceSchedules", {
            "data": {"type": "appPriceSchedules", "relationships": {
                "app": link("apps", app), "baseTerritory": link("territories", "USA"),
                "manualPrices": {"data": [{"type": "appPrices", "id": "${price0}"}]}}},
            "included": [{"type": "appPrices", "id": "${price0}", "attributes": {"startDate": None},
                          "relationships": {"appPricePoint": link("appPricePoints", free[0]["id"])}}]})
    if not availability:
        territories = [t["id"] for t in request(api, "GET", "/territories?limit=200").get("data", [])]
        excluded = set(listing["excluded_territories"])
        write("available in %d territories (not %s)" % (len([t for t in territories if t not in excluded]), ", ".join(sorted(excluded))),
              "POST", "/v2/appAvailabilities", {
                  "data": {"type": "appAvailabilities", "attributes": {"availableInNewTerritories": True},
                           "relationships": {"app": link("apps", app), "territoryAvailabilities": {
                               "data": [{"type": "territoryAvailabilities", "id": "${%s}" % t} for t in territories]}}},
                  "included": [{"type": "territoryAvailabilities", "id": "${%s}" % t, "attributes": {"available": t not in excluded},
                                "relationships": {"territory": link("territories", t)}} for t in territories]})
    return changes


def check(api, app, listing):
    """Everything App Review needs that App Store Connect can tell us about; [] when ready."""
    missing = []
    info = app_info(api, app)
    info_loc = locale_record(api, "/appInfos/%s/appInfoLocalizations" % info["id"])
    attrs = request(api, "GET", "/appInfoLocalizations/%s" % info_loc["id"])["data"]["attributes"]
    if attrs.get("name") not in (listing["name"], listing.get("name_fallback")):
        missing.append("app name is %r" % attrs.get("name"))
    for key in ("subtitle", "privacyPolicyUrl"):
        if not attrs.get(key):
            missing.append("app info %s" % key)
    category = request(api, "GET", "/appInfos/%s?include=primaryCategory" % info["id"])["data"]
    if not category.get("relationships", {}).get("primaryCategory", {}).get("data"):
        missing.append("primary category")
    live = request(api, "GET", "/appInfos/%s/ageRatingDeclaration" % info["id"])["data"]["attributes"]
    unanswered = sorted(set(live) - set(listing["age_rating"]))
    if unanswered:
        missing.append("age rating: Apple now asks %s; answer it in app-store.json" % ", ".join(unanswered))
    differing = sorted(k for k in set(live) & set(listing["age_rating"])
                       if k not in DEPRECATED_AGE_ATTRIBUTES and live.get(k) != listing["age_rating"].get(k))
    if differing:
        missing.append("age rating differs from app-store.json: %s" % ", ".join(differing))
    rights = request(api, "GET", "/apps/%s" % app)["data"]["attributes"].get("contentRightsDeclaration")
    if not rights:
        missing.append("content rights declaration")
    version = editable_version(api, app)
    va = version["attributes"]
    if va.get("versionString") != listing["version"]:
        missing.append("version string is %r" % va.get("versionString"))
    if not va.get("copyright"):
        missing.append("copyright")
    if va.get("releaseType") != listing["release_type"]:
        missing.append("release type is %r" % va.get("releaseType"))
    if not found(api, "/appStoreVersions/%s/build" % version["id"]):
        missing.append("no build attached (asc.py store attach <build>)")
    version_loc = en_us_version_localization(api, version["id"])
    loc = request(api, "GET", "/appStoreVersionLocalizations/%s" % version_loc["id"])["data"]["attributes"]
    for key in ("description", "keywords", "supportUrl"):
        if not loc.get(key):
            missing.append("en-US %s" % key)
    sets = {s["attributes"]["screenshotDisplayType"]: s["id"] for s in
            request(api, "GET", "/appStoreVersionLocalizations/%s/appScreenshotSets" % version_loc["id"]).get("data", [])}
    for display, _ in DISPLAY_TYPES.values():
        shots = request(api, "GET", "/appScreenshotSets/%s/appScreenshots" % sets[display]).get("data", []) if display in sets else []
        done = [s for s in shots if (s["attributes"].get("assetDeliveryState") or {}).get("state") == "COMPLETE"]
        if len(done) < MIN_SHOTS:
            missing.append("%s screenshots: %d of %d ready" % (display, len(done), MIN_SHOTS))
    review = found(api, "/appStoreVersions/%s/appStoreReviewDetail" % version["id"])
    fields = ("contactFirstName", "contactLastName", "contactPhone", "contactEmail")
    if not review or any(not review.get("attributes", {}).get(f) for f in fields):
        missing.append("App Review contact (write ~/.config/endless-mahjong/review-contact.env, then store apply)")
    price = found(api, "/apps/%s/appPriceSchedule" % app)
    if not price or price_is_free(api, price["id"]) is not True:
        missing.append("price: not set to free (store apply)")
    availability = found(api, "/apps/%s/appAvailabilityV2" % app)
    if not availability:
        missing.append("territory availability")
    else:
        leaked = excluded_on_sale(api, availability["id"], set(listing["excluded_territories"]))
        if leaked:
            missing.append("available in excluded territories: %s" % ", ".join(leaked))
    return missing


def png_size(path):
    with open(path, "rb") as handle:
        header = handle.read(24)
    if header[:8] != b"\x89PNG\r\n\x1a\n":
        raise StoreError("%s is not a PNG" % os.path.basename(path))
    return struct.unpack(">II", header[16:24])


def screenshots(api, app, directory, sleep=time.sleep):
    """Replaces the iPhone and iPad screenshot sets with the PNGs in directory (checked before anything is sent)."""
    plan = {}
    for kind, (display, size) in DISPLAY_TYPES.items():
        files = sorted(glob.glob(os.path.join(directory, kind, "*.png")))
        if len(files) < MIN_SHOTS:
            raise StoreError("%s: need at least %d PNGs in %s" % (kind, MIN_SHOTS, os.path.join(directory, kind)))
        for path in files:
            if png_size(path) not in (size, size[::-1]):  # Apple takes the size in portrait or landscape
                raise StoreError("%s is %dx%d; %s needs %dx%d or %dx%d" % ((os.path.basename(path),) + png_size(path) + (display,) + size + size[::-1]))
        plan[display] = files
    version = editable_version(api, app)
    loc = en_us_version_localization(api, version["id"])
    sets = {s["attributes"]["screenshotDisplayType"]: s["id"] for s in
            request(api, "GET", "/appStoreVersionLocalizations/%s/appScreenshotSets" % loc["id"]).get("data", [])}
    done = []
    for display, files in plan.items():
        set_id = sets.get(display)
        if set_id:
            for old in request(api, "GET", "/appScreenshotSets/%s/appScreenshots" % set_id).get("data", []):
                request(api, "DELETE", "/appScreenshots/%s" % old["id"])
        else:
            set_id = request(api, "POST", "/appScreenshotSets", body(
                "appScreenshotSets", attributes={"screenshotDisplayType": display},
                relationships={"appStoreVersionLocalization": link("appStoreVersionLocalizations", loc["id"])}))["data"]["id"]
        for path in files:
            with open(path, "rb") as handle:
                data = handle.read()
            shot = request(api, "POST", "/appScreenshots", body("appScreenshots", attributes={
                "fileName": os.path.basename(path), "fileSize": len(data)},
                relationships={"appScreenshotSet": link("appScreenshotSets", set_id)}))["data"]
            for op in shot["attributes"]["uploadOperations"]:
                api.put_raw(op["url"], op.get("requestHeaders", []), data[op["offset"]:op["offset"] + op["length"]])
            request(api, "PATCH", "/appScreenshots/%s" % shot["id"], body("appScreenshots", shot["id"], {
                "uploaded": True, "sourceFileChecksum": hashlib.md5(data).hexdigest()}))
            for _ in range(60):
                state = (request(api, "GET", "/appScreenshots/%s" % shot["id"])["data"]["attributes"].get("assetDeliveryState") or {}).get("state")
                if state == "COMPLETE":
                    break
                if state == "FAILED":
                    raise StoreError("%s failed Apple's processing" % os.path.basename(path))
                sleep(5)
            else:
                raise StoreError("%s still processing after 5 minutes" % os.path.basename(path))
            done.append("%s %s" % (display, os.path.basename(path)))
    return done


def attach(api, app, build):
    status, payload = api.try_call("GET", "/builds?filter[app]=%s&filter[version]=%s&limit=1" % (app, build))
    data = payload.get("data", []) if status < 400 and isinstance(payload, dict) else []
    if not data or data[0]["attributes"].get("processingState") != "VALID":
        raise StoreError("build %s is not VALID yet" % build)
    version = editable_version(api, app)
    request(api, "PATCH", "/appStoreVersions/%s/relationships/build" % version["id"], {"data": {"type": "builds", "id": data[0]["id"]}})
    return data[0]["id"]


def submit(api, app, listing, privacy_confirmed):
    """Submits the editable version for App Review; refuses unless App Privacy is confirmed and check() finds nothing."""
    if not privacy_confirmed:
        raise StoreError("App Privacy must be published by Badral first (pass --privacy-confirmed once STATUS records it)")
    open_ones = request(api, "GET", "/reviewSubmissions?filter[app]=%s&filter[platform]=IOS&filter[state]=READY_FOR_REVIEW" % app).get("data", [])
    if open_ones:
        # A rerun after the item was added but "submitted" failed: the version is already in the submission (and no
        # longer editable), so only the last step is left. It was checked when the item was added.
        items = request(api, "GET", "/reviewSubmissions/%s/items?include=appStoreVersion" % open_ones[0]["id"]).get("data", [])
        held = {(i.get("relationships", {}).get("appStoreVersion", {}).get("data") or {}).get("id") for i in items}
        versions = request(api, "GET", "/apps/%s/appStoreVersions?filter[platform]=IOS&limit=10" % app).get("data", [])
        ours = [v for v in versions if v["attributes"].get("versionString") == listing["version"] and v["id"] in held]
        if ours:
            request(api, "PATCH", "/reviewSubmissions/%s" % open_ones[0]["id"], body("reviewSubmissions", open_ones[0]["id"], {"submitted": True}))
            return open_ones[0]["id"]
    missing = check(api, app, listing)
    if missing:
        raise StoreError("not ready: %s" % "; ".join(missing))
    version = editable_version(api, app)
    submission = open_ones[0]["id"] if open_ones else request(api, "POST", "/reviewSubmissions", body(
        "reviewSubmissions", attributes={"platform": "IOS"}, relationships={"app": link("apps", app)}))["data"]["id"]
    request(api, "POST", "/reviewSubmissionItems", body("reviewSubmissionItems", relationships={
        "reviewSubmission": link("reviewSubmissions", submission), "appStoreVersion": link("appStoreVersions", version["id"])}))
    request(api, "PATCH", "/reviewSubmissions/%s" % submission, body("reviewSubmissions", submission, {"submitted": True}))
    return submission


def main(api, app, argv):
    if not argv:
        print(__doc__)
        return 2
    command, rest = argv[0], argv[1:]
    try:
        if command == "apply":
            dry_run = "--dry-run" in rest
            for change in apply(api, app, load_listing(), load_contact(), dry_run=dry_run):
                print(("would set " if dry_run else "set ") + change)
            return 0
        if command == "locales":
            dry_run = "--dry-run" in rest
            for change in apply_locales(api, app, load_listing(), load_locales(), dry_run=dry_run):
                print(("would: " if dry_run else "") + change)
            return 0
        if command == "check":
            missing = check(api, app, load_listing())
            for item in missing:
                print("MISSING " + item)
            print("NOTE App Privacy is not readable through the API; STATUS must record Badral's 'privacy published'")
            print("READY" if not missing else "NOT READY (%d)" % len(missing))
            return 0 if not missing else 1
        if command == "screenshots" and rest:
            for item in screenshots(api, app, rest[0]):
                print("uploaded " + item)
            return 0
        if command == "attach" and rest:
            print("attached build %s (%s)" % (rest[0], attach(api, app, rest[0])))
            return 0
        if command == "submit":
            print("SUBMITTED %s" % submit(api, app, load_listing(), "--privacy-confirmed" in rest))
            return 0
        print(__doc__)
        return 2
    except StoreError as error:
        print("store: %s" % error, file=sys.stderr)
        return 1
