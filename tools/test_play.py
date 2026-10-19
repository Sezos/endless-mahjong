import json, os, tempfile, time, unittest, urllib.error
from unittest import mock
import jwtlite
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import rsa
import play

def service_account(tmp):
    key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    pem = key.private_bytes(serialization.Encoding.PEM, serialization.PrivateFormat.PKCS8, serialization.NoEncryption()).decode()
    info = {"client_email": "ci@example.iam.gserviceaccount.com", "private_key": pem, "private_key_id": "kid1",
            "token_uri": "https://oauth2.googleapis.com/token"}
    path = os.path.join(tmp, "sa.json"); json.dump(info, open(path, "w"))
    return path, key.public_key()

class Credentials(unittest.TestCase):
    def test_missing_file_names_the_path(self):
        with self.assertRaises(play.MissingCredentials) as ctx:
            play.load_credentials("/nope/sa.json")
        self.assertIn("/nope/sa.json", str(ctx.exception))

    def test_missing_field_is_named(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "sa.json"); json.dump({"client_email": "x"}, open(path, "w"))
            with self.assertRaises(play.MissingCredentials) as ctx:
                play.load_credentials(path)
            self.assertIn("private_key", str(ctx.exception))

    def test_assertion_is_a_signed_service_account_jwt(self):
        with tempfile.TemporaryDirectory() as tmp:
            path, public = service_account(tmp)
            info = play.load_credentials(path)
            token = play.assertion(info, 1000)
            claims = jwtlite.verify(token, public, "RS256")
            self.assertEqual(claims["aud"], info["token_uri"])
            self.assertEqual(claims["iss"], info["client_email"])
            self.assertEqual(claims["scope"], play.SCOPE)
            self.assertEqual(claims["exp"] - claims["iat"], 3600)
            self.assertEqual(jwtlite.header(token)["kid"], "kid1")

class Tokens(unittest.TestCase):
    def test_access_token_is_renewed_before_it_expires(self):
        api = play.Api({"token_uri": "u"}, opener=None)
        with mock.patch.object(play, "assertion", return_value="a"), \
             mock.patch.object(api, "_exchange", side_effect=["t1", "t2"]) as exchange, \
             mock.patch.object(play.time, "time", side_effect=[0, 100, 3100]):
            self.assertEqual(api.token(), "t1")
            self.assertEqual(api.token(), "t1")
            self.assertEqual(api.token(), "t2")
        self.assertEqual(exchange.call_count, 2)

class VersionCodes(unittest.TestCase):
    def test_next_code_exceeds_play_and_local(self):
        self.assertEqual(play.next_version_code([{"versionCode": 4}, {"versionCode": 9}], 3), 10)
        self.assertEqual(play.next_version_code([{"versionCode": 2}], 7), 8)
        self.assertEqual(play.next_version_code([], 0), 1)

    def test_local_record_round_trips_and_defaults_to_zero(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "code")
            self.assertEqual(play.read_local_code(path), 0)
            play.write_local_code(12, path)
            self.assertEqual(play.read_local_code(path), 12)
            play.write_local_code(5, path)
            self.assertEqual(play.read_local_code(path), 12, "the record never goes backwards")

class TrackBodies(unittest.TestCase):
    def test_track_body_draft_release(self):
        body = play.track_body("internal", "0.6.0", 7, "draft", "Try the menu")
        self.assertEqual(body["track"], "internal")
        release = body["releases"][0]
        self.assertEqual(release["versionCodes"], ["7"])
        self.assertEqual(release["status"], "draft")
        self.assertEqual(release["name"], "0.6.0 (7)")
        self.assertEqual(release["releaseNotes"], [{"language": "en-US", "text": "Try the menu"}])

    def test_track_body_truncates_notes_to_the_play_limit(self):
        body = play.track_body("internal", "0.6.0", 7, "completed", "x" * 900)
        self.assertEqual(len(body["releases"][0]["releaseNotes"][0]["text"]), 500)

    def test_track_body_takes_notes_per_language(self):
        body = play.track_body("production", "1.0.1", 6, "draft", {"mn-MN": "Шинэ" * 200, "en-US": "New"})
        notes = body["releases"][0]["releaseNotes"]
        self.assertEqual([n["language"] for n in notes], ["en-US", "mn-MN"])
        self.assertEqual(notes[0]["text"], "New")
        self.assertEqual(len(notes[1]["text"]), play.NOTES_LIMIT)

    def test_store_notes_reads_each_language_folder(self):
        notes = play.store_notes(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs", "store", "play"))
        self.assertIn("en-US", notes)
        self.assertTrue(all(text and len(text) <= play.NOTES_LIMIT for text in notes.values()))

    def test_track_body_rejects_unknown_status(self):
        with self.assertRaises(ValueError):
            play.track_body("internal", "0.6.0", 7, "live", "n")

class Premium(unittest.TestCase):
    def test_money_splits_dollars_and_nanos(self):
        self.assertEqual(play.money("5.99"), {"currencyCode": "USD", "units": "5", "nanos": 990000000})
        self.assertEqual(play.money("4"), {"currencyCode": "USD", "units": "4", "nanos": 0})

    def test_premium_prices_every_region_then_activates(self):
        api = mock.Mock()
        api.call.side_effect = [{"convertedRegionPrices": {"US": {"price": {"currencyCode": "USD", "units": "5", "nanos": 990000000}},
                                                           "DE": {"price": {"currencyCode": "EUR", "units": "5", "nanos": 990000000}}},
                                 "regionVersion": {"version": "2025/03"}}, {}, {}]
        self.assertEqual(play.premium(api), 2)
        convert, patch, activate = api.call.call_args_list
        self.assertEqual(convert.args[:2], ("POST", "/pricing:convertRegionPrices"))
        self.assertTrue(patch.args[1].startswith("/onetimeproducts/endlessmahjong.premium?allowMissing=true"))
        self.assertIn("regionsVersion.version=2025%2F03", patch.args[1])
        configs = patch.args[2]["purchaseOptions"][0]["regionalPricingAndAvailabilityConfigs"]
        self.assertEqual([c["regionCode"] for c in configs], ["DE", "US"])
        self.assertEqual(activate.args[1], "/oneTimeProducts/endlessmahjong.premium/purchaseOptions:batchUpdateStates")
        self.assertEqual([l["languageCode"] for l in patch.args[2]["listings"]], ["en-US", "de-DE", "fr-FR", "es-ES", "pt-BR"])
        self.assertTrue(all(len(l["description"]) <= 200 and len(l["title"]) <= 55 for l in patch.args[2]["listings"]))

    def test_premium_stops_when_play_converts_nothing(self):
        api = mock.Mock(); api.call.return_value = {}
        with self.assertRaises(play.PlayError):
            play.premium(api)
        self.assertEqual(api.call.call_count, 1)


class Uploads(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.aab = os.path.join(self.tmp.name, "g.aab"); open(self.aab, "wb").write(b"PK")

    def tearDown(self):
        self.tmp.cleanup()

    def test_upload_runs_the_edit_in_order(self):
        api = mock.Mock()
        api.call.side_effect = [{"id": "e1"}, {}, {}]
        api.request.return_value = {"versionCode": 11}
        code = play.upload(api, self.aab, "internal", "draft", "0.6.0", "notes")
        self.assertEqual(code, 11)
        calls = [c.args[:2] for c in api.call.call_args_list]
        self.assertEqual(calls, [("POST", "/edits"), ("PUT", "/edits/e1/tracks/internal"), ("POST", "/edits/e1:commit")])
        self.assertIn("/edits/e1/bundles?uploadType=media", api.request.call_args.args[1])

    def test_failed_upload_deletes_the_edit(self):
        api = mock.Mock()
        api.call.side_effect = [{"id": "e2"}, {}]
        api.request.side_effect = play.PlayError("bundle rejected")
        with self.assertRaises(play.PlayError):
            play.upload(api, self.aab, "internal", "draft", "0.6.0", "notes")
        self.assertEqual(api.call.call_args_list[-1].args[:2], ("DELETE", "/edits/e2"))

class Requests(unittest.TestCase):
    def _api(self, error):
        api = play.Api({"token_uri": "u"}, opener=mock.Mock(side_effect=error))
        api._token, api._signed_at = "t", time.time()
        return api

    def test_server_errors_throttling_and_network_drops_are_transient(self):
        for error in (urllib.error.HTTPError("u", 503, "x", {}, None), urllib.error.HTTPError("u", 429, "x", {}, None),
                      urllib.error.URLError("down"), TimeoutError()):
            with self.assertRaises(play.TransientError):
                self._api(error).call("GET", "/edits/e/bundles")

    def test_client_errors_are_fatal_with_detail(self):
        with self.assertRaises(play.PlayError):
            self._api(urllib.error.HTTPError("u", 403, "forbidden", {}, None)).call("GET", "/edits/e/bundles")

class NextCode(unittest.TestCase):
    def test_falls_back_to_the_local_record_when_play_refuses_or_is_unreachable(self):
        for failure in (play.PlayError("GET /edits: HTTP 404 package not found"), play.PlayError("HTTP 403"),
                        play.TransientError("down"), play.MissingCredentials("no key")):
            with mock.patch.object(play, "load_credentials", return_value={"token_uri": "u"}), \
                 mock.patch.object(play, "play_bundles", side_effect=failure), \
                 mock.patch.object(play, "read_local_code", return_value=4), \
                 mock.patch("sys.stderr"):
                self.assertEqual(play.next_code(), 5, repr(failure))

    def test_uses_play_when_it_answers(self):
        with mock.patch.object(play, "load_credentials", return_value={"token_uri": "u"}), \
             mock.patch.object(play, "play_bundles", return_value=[{"versionCode": 9}]), \
             mock.patch.object(play, "read_local_code", return_value=4):
            self.assertEqual(play.next_code(), 10)


class Retries(unittest.TestCase):
    def args(self, expect=None):
        return mock.Mock(aab="a.aab", track="internal", status="draft", version="0.6.0", notes="n", expect_code=expect)

    def test_a_timed_out_upload_that_landed_is_not_uploaded_again(self):
        with mock.patch.object(play, "upload", side_effect=play.TransientError("timeout")) as up, \
             mock.patch.object(play, "play_bundles", return_value=[{"versionCode": 7}]), \
             mock.patch.object(play.time, "sleep"), mock.patch("sys.stderr"):
            self.assertEqual(play.upload_with_retries(mock.Mock(), self.args(expect=7)), 7)
        self.assertEqual(up.call_count, 1)

    def test_gives_up_after_the_attempts_without_a_final_sleep(self):
        with mock.patch.object(play, "upload", side_effect=play.TransientError("timeout")), \
             mock.patch.object(play, "play_bundles", return_value=[]), \
             mock.patch.object(play.time, "sleep") as sleep, mock.patch("sys.stderr"):
            self.assertIsNone(play.upload_with_retries(mock.Mock(), self.args(expect=7), attempts=3))
        self.assertEqual(sleep.call_count, 2)

    def test_upload_timeout_scales_with_size(self):
        self.assertEqual(play.upload_timeout(10 * 1000 * 1000), 900)
        self.assertEqual(play.upload_timeout(150 * 1000 * 1000), 3000)


class FirstUpload(unittest.TestCase):
    def test_an_unknown_package_explains_the_manual_first_upload(self):
        stderr = mock.Mock()
        with mock.patch.object(play, "load_credentials", return_value={"token_uri": "u"}), \
             mock.patch.object(play, "upload_with_retries", side_effect=play.PlayError("POST /edits: HTTP 404 not found")), \
             mock.patch("sys.stderr", stderr):
            code = play.main(["upload", "g.aab", "--version", "0.6.0", "--notes", "n"])
        self.assertEqual(code, 7)
        self.assertIn("Upload the first AAB by hand", "".join(c.args[0] for c in stderr.write.call_args_list))

    def test_missing_credentials_exit_3(self):
        with mock.patch.object(play, "load_credentials", side_effect=play.MissingCredentials("none")), mock.patch("sys.stderr"):
            self.assertEqual(play.main(["upload", "g.aab", "--version", "0.6.0", "--notes", "n"]), 3)



class Listing(unittest.TestCase):
    def store(self):
        root = tempfile.mkdtemp()
        for locale in ("en-US", "mn-MN"):
            os.makedirs(os.path.join(root, locale))
            for name, text in (("title", "Grove Duel"), ("short_description", "Two guardians."), ("full_description", "Long text.")):
                with open(os.path.join(root, locale, name + ".txt"), "w", encoding="utf-8") as handle:
                    handle.write(text + "\n")
        return root

    def images(self):
        root = tempfile.mkdtemp()
        os.makedirs(os.path.join(root, "phone"))
        for name in ("icon.png", "feature.png", os.path.join("phone", "1.png"), os.path.join("phone", "2.png")):
            with open(os.path.join(root, name), "wb") as handle:
                handle.write(b"\x89PNG fake")
        return root

    def test_listing_bodies_cover_both_locales(self):
        bodies = play.listing_bodies(self.store())
        self.assertEqual(sorted(bodies), ["en-US", "mn-MN"])
        self.assertEqual(bodies["mn-MN"], {"language": "mn-MN", "title": "Grove Duel", "shortDescription": "Two guardians.",
                                           "fullDescription": "Long text."})

    def test_update_listing_replaces_images_and_commits(self):
        calls = []

        class FakeApi:
            def call(self, method, path, body=None):
                calls.append((method, path))
                return {"id": "e1"} if path == "/edits" else {}

            def request(self, method, url, body=None, data=None, content_type="application/json", timeout=120):
                calls.append((method, url.split(play.PACKAGE)[-1]))
                return {}
        self.assertEqual(play.update_listing(FakeApi(), self.store(), self.images()), ["en-US", "mn-MN"])
        self.assertIn(("PUT", "/edits/e1/listings/en-US"), calls)
        self.assertIn(("PUT", "/edits/e1/listings/mn-MN"), calls)
        for locale in ("en-US", "mn-MN"):
            self.assertIn(("DELETE", "/edits/e1/listings/%s/phoneScreenshots" % locale), calls)
            self.assertEqual(calls.count(("POST", "/edits/e1/listings/%s/phoneScreenshots?uploadType=media" % locale)), 2)
            self.assertIn(("POST", "/edits/e1/listings/%s/icon?uploadType=media" % locale), calls)
            self.assertIn(("POST", "/edits/e1/listings/%s/featureGraphic?uploadType=media" % locale), calls)
        self.assertEqual(calls[-1], ("POST", "/edits/e1:commit"))

    def test_each_language_gets_its_own_screenshots(self):
        # 1.1.0: captioned screenshots in English and Mongolian, in phone/<locale>/ (a flat phone/ still serves both).
        calls = []
        images = tempfile.mkdtemp()
        for name in ("icon.png", "feature.png", os.path.join("phone", "en-US", "1.png"), os.path.join("phone", "en-US", "2.png"),
                     os.path.join("phone", "en-US", "3.png"), os.path.join("phone", "mn-MN", "1.png")):
            os.makedirs(os.path.dirname(os.path.join(images, name)), exist_ok=True)
            with open(os.path.join(images, name), "wb") as handle:
                handle.write(name.encode())
        sent = []

        class FakeApi:
            def call(self, method, path, body=None):
                calls.append((method, path))
                return {"id": "e1"} if path == "/edits" else {}

            def request(self, method, url, body=None, data=None, content_type="application/json", timeout=120):
                if "phoneScreenshots?" in url: sent.append((url.split("/listings/")[1].split("/")[0], data))
                return {}
        play.update_listing(FakeApi(), self.store(), images)
        self.assertEqual([d for l, d in sent if l == "en-US"],
                         [os.path.join("phone", "en-US", n).encode() for n in ("1.png", "2.png", "3.png")])
        self.assertEqual([d for l, d in sent if l == "mn-MN"], [os.path.join("phone", "mn-MN", "1.png").encode()])

    def test_update_listing_sets_contact_details_when_present(self):
        calls = []

        class FakeApi:
            def call(self, method, path, body=None):
                calls.append((method, path, body))
                return {"id": "e1"} if path == "/edits" else {}

            def request(self, method, url, body=None, data=None, content_type="application/json", timeout=120):
                return {}
        store = self.store()
        with open(os.path.join(store, "details.json"), "w", encoding="utf-8") as handle:
            json.dump({"contactEmail": "a@b.dev", "contactWebsite": "https://x.dev/", "defaultLanguage": "en-US"}, handle)
        play.update_listing(FakeApi(), store, self.images())
        self.assertIn(("PUT", "/edits/e1/details", {"contactEmail": "a@b.dev", "contactWebsite": "https://x.dev/",
                                                    "defaultLanguage": "en-US"}), calls)

    def test_update_listing_uploads_tablet_screenshots_when_present(self):
        calls = []

        class FakeApi:
            def call(self, method, path, body=None):
                return {"id": "e1"} if path == "/edits" else {}

            def request(self, method, url, body=None, data=None, content_type="application/json", timeout=120):
                calls.append((method, url.split(play.PACKAGE)[-1]))
                return {}
        images = self.images()
        os.makedirs(os.path.join(images, "tablet"))
        with open(os.path.join(images, "tablet", "01.png"), "wb") as handle:
            handle.write(b"\x89PNG fake")
        play.update_listing(FakeApi(), self.store(), images)
        for kind in ("sevenInchScreenshots", "tenInchScreenshots"):
            self.assertIn(("POST", "/edits/e1/listings/en-US/%s?uploadType=media" % kind), calls)

    def test_update_listing_abandons_the_edit_on_failure(self):
        calls = []

        class FakeApi:
            def call(self, method, path, body=None):
                calls.append((method, path))
                if method == "PUT":
                    raise play.PlayError("PUT listing: HTTP 400")
                return {"id": "e1"} if path == "/edits" else {}

            def request(self, *args, **kwargs):
                return {}
        with self.assertRaises(play.PlayError):
            play.update_listing(FakeApi(), self.store(), self.images())
        self.assertEqual(calls[-1], ("DELETE", "/edits/e1"))
        self.assertNotIn(("POST", "/edits/e1:commit"), calls)

    def test_a_public_production_release_needs_the_public_flag(self):
        calls = []

        class FakeApi:
            def call(self, method, path, body=None):
                calls.append((method, path))
                return {"id": "e3"} if path == "/edits" else {}
        with self.assertRaises(play.PlayError) as raised:
            play.promote(FakeApi(), "production", 7, "completed", "1.0.0", "First release.")
        self.assertIn("--public", str(raised.exception))
        self.assertEqual(calls, [], "nothing is sent without the flag")
        play.promote(FakeApi(), "production", 7, "completed", "1.0.0", "First release.", public=True)
        self.assertIn(("PUT", "/edits/e3/tracks/production"), calls)

    def test_promote_abandons_its_edit_on_failure(self):
        calls = []

        class FakeApi:
            def call(self, method, path, body=None):
                calls.append((method, path))
                if method == "PUT":
                    raise play.PlayError("PUT track: HTTP 400")
                return {"id": "e4"} if path == "/edits" else {}
        with self.assertRaises(play.PlayError):
            play.promote(FakeApi(), "production", 7, "draft", "1.0.0", "First release.")
        self.assertEqual(calls[-1], ("DELETE", "/edits/e4"))

    def test_promote_puts_the_track_without_uploading(self):
        calls = []

        class FakeApi:
            def call(self, method, path, body=None):
                calls.append((method, path, body))
                return {"id": "e2"} if path == "/edits" else {}
        play.promote(FakeApi(), "production", 7, "draft", "1.0.0", "First release.")
        put = [c for c in calls if c[0] == "PUT"][0]
        self.assertEqual(put[1], "/edits/e2/tracks/production")
        self.assertEqual(put[2]["releases"][0]["versionCodes"], ["7"])
        self.assertEqual(put[2]["releases"][0]["status"], "draft")
        self.assertEqual(calls[-1][1], "/edits/e2:commit")

if __name__ == "__main__":
    unittest.main()
