import json, os, tempfile, unittest
import asc_store


class FakeApi:
    """Records calls; GETs must be scripted, writes answer 201 with a new id unless scripted.
    A route scripted with several responses answers them in order and then repeats the last."""
    def __init__(self):
        self.routes, self.calls = {}, []

    def on(self, method, path, payload=None, status=200):
        return self.on_each(method, path, [(payload if payload is not None else {}, status)])

    def on_each(self, method, path, responses):
        self.routes[(method, path)] = [(status, payload) for payload, status in responses]
        return self

    def try_call(self, method, path, body=None):
        self.calls.append((method, path, body))
        if (method, path) in self.routes:
            queue = self.routes[(method, path)]
            return queue.pop(0) if len(queue) > 1 else queue[0]
        if method == "GET":
            raise AssertionError("unscripted GET " + path)
        return 201, {"data": {"id": "new-%d" % len(self.calls), "attributes": {}}}

    def writes(self):
        return [(m, p, b) for (m, p, b) in self.calls if m != "GET"]


APP = "6814047617"
RATING = {"violenceCartoonOrFantasy": "INFREQUENT_OR_MILD", "gambling": False, "kidsAgeBand": None}


def listing(**overrides):
    base = {"name": "Grove Duel", "name_fallback": "Grove Duel: Guardians", "subtitle": "A lane duel of guardians",
            "privacy_url": "https://x/privacy.html", "support_url": "https://x/support.html", "marketing_url": "https://x/",
            "version": "1.0.0", "copyright": "2026 Someone", "release_type": "MANUAL", "primary_category": "GAMES",
            "subcategories": ["GAMES_STRATEGY", "GAMES_ACTION"], "content_rights": "USES_THIRD_PARTY_CONTENT",
            "excluded_territories": ["CHN"], "age_rating": dict(RATING),
            "description": "Two guardians.", "keywords": "moba,lane", "promotional_text": "Quick match.", "review_notes": "No login."}
    base.update(overrides)
    return base


CONTACT = {"REVIEW_FIRST_NAME": "Ada", "REVIEW_LAST_NAME": "Tester", "REVIEW_PHONE": "+97699112233", "REVIEW_EMAIL": "ada@example.com"}


def scripted(version_state="PREPARE_FOR_SUBMISSION", review_detail=None, price=None, availability=None):
    api = FakeApi()
    api.on("GET", "/apps/%s/appInfos" % APP, {"data": [{"id": "info1", "attributes": {"state": "PREPARE_FOR_SUBMISSION"}}]})
    api.on("GET", "/appInfos/info1/appInfoLocalizations", {"data": [{"id": "iloc", "attributes": {"locale": "en-US"}}]})
    api.on("GET", "/appInfos/info1/ageRatingDeclaration",
           {"data": {"id": "age1", "attributes": {"violenceCartoonOrFantasy": None, "gambling": None, "kidsAgeBand": None}}})
    api.on("GET", "/apps/%s/appStoreVersions?filter[platform]=IOS&limit=10" % APP,
           {"data": [{"id": "ver1", "attributes": {"appVersionState": version_state, "versionString": "1.0"}}]})
    api.on("GET", "/appStoreVersions/ver1/appStoreVersionLocalizations", {"data": [{"id": "vloc", "attributes": {"locale": "en-US"}}]})
    api.on("GET", "/appStoreVersions/ver1/appStoreReviewDetail", {"data": review_detail})
    if price:
        api.on("GET", "/apps/%s/appPriceSchedule" % APP, {"data": price})
        api.on("GET", "/appPriceSchedules/%s/manualPrices?include=appPricePoint&fields[appPricePoints]=customerPrice&limit=50" % price["id"],
               {"data": [{"id": "mp1"}], "included": [{"type": "appPricePoints", "id": "pp-free", "attributes": {"customerPrice": "0.0"}}]})
    else:
        api.on("GET", "/apps/%s/appPriceSchedule" % APP, "no schedule", 404)
    if availability:
        api.on("GET", "/apps/%s/appAvailabilityV2" % APP, {"data": availability})
        api.on("GET", "/v2/appAvailabilities/%s/territoryAvailabilities?include=territory&limit=200" % availability["id"],
               {"data": [{"attributes": {"available": t != "CHN"}, "relationships": {"territory": {"data": {"id": t}}}}
                         for t in ("USA", "MNG", "CHN")]})
    else:
        api.on("GET", "/apps/%s/appAvailabilityV2" % APP, "none", 404)
    api.on("GET", "/apps/%s/appPricePoints?filter[territory]=USA&limit=200" % APP,
           {"data": [{"id": "pp-paid", "attributes": {"customerPrice": "0.99"}}, {"id": "pp-free", "attributes": {"customerPrice": "0.0"}}]})
    api.on("GET", "/territories?limit=200", {"data": [{"id": "USA"}, {"id": "MNG"}, {"id": "CHN"}]})
    return api


class Apply(unittest.TestCase):
    def test_apply_writes_every_part(self):
        api = scripted()
        asc_store.apply(api, APP, listing(), CONTACT)
        paths = [p for (_, p, _) in api.writes()]
        for expected in ("/appInfoLocalizations/iloc", "/appInfos/info1", "/ageRatingDeclarations/age1", "/apps/%s" % APP,
                         "/appStoreVersions/ver1", "/appStoreVersionLocalizations/vloc", "/appStoreReviewDetails",
                         "/appPriceSchedules", "/v2/appAvailabilities"):
            self.assertIn(expected, paths)
        version = next(b for (m, p, b) in api.writes() if p == "/appStoreVersions/ver1")
        self.assertEqual(version["data"]["attributes"], {"versionString": "1.0.0", "copyright": "2026 Someone", "releaseType": "MANUAL"})
        rating = next(b for (m, p, b) in api.writes() if p == "/ageRatingDeclarations/age1")
        self.assertEqual(rating["data"]["attributes"], RATING)
        price = next(b for (m, p, b) in api.writes() if p == "/appPriceSchedules")
        self.assertIn("pp-free", json.dumps(price))
        self.assertNotIn("pp-paid", json.dumps(price))
        availability = next(b for (m, p, b) in api.writes() if p == "/v2/appAvailabilities")
        included = {x["id"]: x["attributes"]["available"] for x in availability["included"]}
        self.assertEqual(included, {"${USA}": True, "${MNG}": True, "${CHN}": False})
        self.assertTrue(availability["data"]["attributes"]["availableInNewTerritories"])

    def test_deprecated_age_rating_attribute_is_answered_but_not_sent(self):
        # Apple refuses ageRatingOverride once ageRatingOverrideV2 is set (STATE_ERROR.AGE_RATING_OVERRIDE_V1_AND_V2_NOT_ALLOWED).
        rating = dict(RATING, ageRatingOverride="NONE", ageRatingOverrideV2="NONE")
        api = scripted().on("GET", "/appInfos/info1/ageRatingDeclaration",
                            {"data": {"id": "age1", "attributes": {k: None for k in rating}}})
        asc_store.apply(api, APP, listing(age_rating=rating), CONTACT)
        sent = next(b for (m, p, b) in api.writes() if p == "/ageRatingDeclarations/age1")["data"]["attributes"]
        self.assertNotIn("ageRatingOverride", sent)
        self.assertEqual(sent["ageRatingOverrideV2"], "NONE")

    def test_dry_run_writes_nothing_and_describes_changes(self):
        api = scripted()
        changes = asc_store.apply(api, APP, listing(), CONTACT, dry_run=True)
        self.assertEqual(api.writes(), [])
        self.assertTrue(any("version 1.0.0" in c for c in changes))

    def test_apply_twice_patches_existing_records(self):
        api = scripted(review_detail={"id": "rd1", "attributes": {}}, price={"id": "ps1"}, availability={"id": "av1"})
        asc_store.apply(api, APP, listing(), CONTACT)
        paths = [p for (_, p, _) in api.writes()]
        self.assertIn("/appStoreReviewDetails/rd1", paths)
        self.assertNotIn("/appStoreReviewDetails", paths)
        self.assertNotIn("/appPriceSchedules", paths)
        self.assertNotIn("/v2/appAvailabilities", paths)

    def test_apply_refuses_when_no_version_is_editable(self):
        api = scripted(version_state="WAITING_FOR_REVIEW")
        with self.assertRaises(asc_store.StoreError) as raised:
            asc_store.apply(api, APP, listing(), CONTACT)
        self.assertIn("WAITING_FOR_REVIEW", str(raised.exception))
        self.assertEqual(api.writes(), [])

    def test_unanswered_age_rating_attribute_stops_before_writing(self):
        api = scripted()
        with self.assertRaises(asc_store.StoreError) as raised:
            asc_store.apply(api, APP, listing(age_rating={"violenceCartoonOrFantasy": "NONE", "kidsAgeBand": None}), CONTACT)
        self.assertIn("gambling", str(raised.exception))
        self.assertEqual(api.writes(), [])

    def test_unknown_age_rating_key_is_refused(self):
        api = scripted()
        with self.assertRaises(asc_store.StoreError) as raised:
            asc_store.apply(api, APP, listing(age_rating=dict(RATING, gamblng=False)), CONTACT)
        self.assertIn("gamblng", str(raised.exception))
        self.assertEqual(api.writes(), [])

    def test_taken_name_falls_back(self):
        api = scripted().on_each("PATCH", "/appInfoLocalizations/iloc",
                                 [("The app name you entered is already being used.", 409), ({"data": {"id": "iloc"}}, 200)])
        changes = asc_store.apply(api, APP, listing(), CONTACT)
        names = [b["data"]["attributes"]["name"] for (m, p, b) in api.calls if m == "PATCH" and p == "/appInfoLocalizations/iloc"]
        self.assertEqual(names, ["Grove Duel", "Grove Duel: Guardians"])
        self.assertTrue(any("name taken" in c for c in changes))
        self.assertFalse(any(c.startswith("name Grove Duel,") for c in changes), "a refused name is not reported as set")

    def test_other_name_errors_are_not_mistaken_for_taken(self):
        api = scripted().on("PATCH", "/appInfoLocalizations/iloc", "subtitle is too long", 422)
        with self.assertRaises(asc_store.StoreError):
            asc_store.apply(api, APP, listing(), CONTACT)

    def test_without_contact_file_review_notes_still_apply(self):
        api = scripted()
        asc_store.apply(api, APP, listing(), None)
        body = next(b for (m, p, b) in api.writes() if p == "/appStoreReviewDetails")
        self.assertNotIn("contactEmail", body["data"]["attributes"])
        self.assertEqual(body["data"]["attributes"]["notes"], "No login.")

    def test_an_empty_price_schedule_gets_a_free_price(self):
        # Found live: App Store Connect keeps a schedule with no prices, and every territory reads CANNOT_SELL.
        api = scripted(price={"id": "ps1"}, availability={"id": "av1"})
        api.on("GET", "/appPriceSchedules/ps1/manualPrices?include=appPricePoint&fields[appPricePoints]=customerPrice&limit=50",
               {"data": [], "included": []})
        asc_store.apply(api, APP, listing(), CONTACT)
        body = next(b for (m, p, b) in api.writes() if p == "/appPriceSchedules")
        self.assertIn("pp-free", json.dumps(body))

    def test_a_new_apps_price_schedule_without_prices_gets_a_free_price(self):
        # Found live on a brand-new record: the schedule exists but its manual prices answer 404.
        api = scripted(price={"id": "ps1"}, availability={"id": "av1"})
        api.on("GET", "/appPriceSchedules/ps1/manualPrices?include=appPricePoint&fields[appPricePoints]=customerPrice&limit=50",
               "not found", 404)
        api.on("GET", "/apps/%s/appPricePoints?filter[territory]=USA&limit=200" % APP,
               {"data": [{"id": "pp-free", "attributes": {"customerPrice": "0.0"}}]})
        asc_store.apply(api, APP, listing(), CONTACT)
        body = next(b for (m, p, b) in api.writes() if p == "/appPriceSchedules")
        self.assertIn("pp-free", json.dumps(body))

    def test_a_paid_price_is_replaced_by_free(self):
        api = scripted(price={"id": "ps1"}, availability={"id": "av1"})
        api.on("GET", "/appPriceSchedules/ps1/manualPrices?include=appPricePoint&fields[appPricePoints]=customerPrice&limit=50",
               {"data": [{"id": "mp1"}], "included": [{"type": "appPricePoints", "id": "pp-paid", "attributes": {"customerPrice": "0.99"}}]})
        asc_store.apply(api, APP, listing(), CONTACT)
        self.assertIn("/appPriceSchedules", [p for (m, p, _) in api.writes() if m == "POST"])

    def test_a_409_that_is_not_a_taken_name_is_not_a_fallback(self):
        api = scripted().on("PATCH", "/appInfoLocalizations/iloc", "ENTITY_ERROR.ATTRIBUTE.INVALID: subtitle has invalid characters", 409)
        with self.assertRaises(asc_store.StoreError):
            asc_store.apply(api, APP, listing(), CONTACT)
        names = [b["data"]["attributes"]["name"] for (m, p, b) in api.calls if m == "PATCH" and p == "/appInfoLocalizations/iloc"]
        self.assertEqual(names, ["Grove Duel"], "no fallback name on an unrelated 409")

    def test_redaction_covers_reformatted_contact_values(self):
        contact = dict(CONTACT, REVIEW_PHONE="+976 9911 2233", REVIEW_EMAIL="Ada@Example.com")
        echo = "phone +97699112233 or '+976 9911 2233' and email ada@example.com invalid; " + "x" * 700 + " Ada@Example.com"
        api = scripted().on("POST", "/appStoreReviewDetails", echo, 409)
        with self.assertRaises(asc_store.StoreError) as raised:
            asc_store.apply(api, APP, listing(), contact)
        text = str(raised.exception).lower()
        for fragment in ("97699112233", "9911 2233", "ada@example.com"):
            self.assertNotIn(fragment, text)

    def test_an_existing_review_record_waits_for_the_contact_file(self):
        # Found live: Apple refuses to PATCH a review record without contactFirstName and the other contact fields.
        api = scripted(review_detail={"id": "rd1", "attributes": {"notes": "old"}}, price={"id": "ps1"}, availability={"id": "av1"})
        changes = asc_store.apply(api, APP, listing(), None)
        self.assertNotIn("/appStoreReviewDetails/rd1", [p for (m, p, _) in api.writes()])
        self.assertTrue(any("waits for the contact file" in c for c in changes))

    def test_review_detail_error_redacts_contact(self):
        api = scripted().on("POST", "/appStoreReviewDetails", "contactPhone '+97699112233' for ada@example.com (Ada Tester) is invalid", 409)
        with self.assertRaises(asc_store.StoreError) as raised:
            asc_store.apply(api, APP, listing(), CONTACT)
        text = str(raised.exception)
        for secret in CONTACT.values():
            self.assertNotIn(secret, text)
        self.assertIn("***", text)


class Locales(unittest.TestCase):
    TEXTS = {"name": "Endless Mahjong: Große Steine", "subtitle": "Ohne Zeitdruck", "description": "Große Steine.",
             "keywords": "solitär", "promotional_text": "Kein Zeitdruck."}

    def test_creates_missing_languages_and_updates_existing_ones(self):
        api = scripted()
        api.on("GET", "/appInfos/info1/appInfoLocalizations",
               {"data": [{"id": "iloc", "attributes": {"locale": "en-US"}}, {"id": "iloc-fr", "attributes": {"locale": "fr-FR"}}]})
        changes = asc_store.apply_locales(api, APP, listing(), {"de-DE": self.TEXTS, "fr-FR": self.TEXTS})
        self.assertEqual(changes, ["de-DE created appInfoLocalizations", "fr-FR updated appInfoLocalizations",
                                   "de-DE created appStoreVersionLocalizations", "fr-FR created appStoreVersionLocalizations"])
        writes = api.writes()
        created = writes[0][2]["data"]
        self.assertEqual((writes[0][0], writes[0][1]), ("POST", "/appInfoLocalizations"))
        self.assertEqual(created["attributes"]["locale"], "de-DE")
        self.assertEqual(created["relationships"]["appInfo"]["data"]["id"], "info1")
        self.assertEqual((writes[1][0], writes[1][1]), ("PATCH", "/appInfoLocalizations/iloc-fr"))
        self.assertNotIn("locale", writes[1][2]["data"]["attributes"])
        self.assertEqual(writes[2][2]["data"]["relationships"]["appStoreVersion"]["data"]["id"], "ver1")
        self.assertNotIn("whatsNew", writes[2][2]["data"]["attributes"])

    def test_version_records_apple_made_with_the_name_are_updated_not_created(self):
        api = scripted()
        api.on("GET", "/appStoreVersions/ver1/appStoreVersionLocalizations",
               {"data": [{"id": "vloc", "attributes": {"locale": "en-US"}}, {"id": "vloc-de", "attributes": {"locale": "de-DE"}}]})
        changes = asc_store.apply_locales(api, APP, listing(), {"de-DE": self.TEXTS})
        self.assertEqual(changes[-1], "de-DE updated appStoreVersionLocalizations")
        self.assertEqual(api.writes()[-1][:2], ("PATCH", "/appStoreVersionLocalizations/vloc-de"))

    def test_dry_run_writes_nothing(self):
        api = scripted()
        changes = asc_store.apply_locales(api, APP, listing(), {"de-DE": self.TEXTS}, dry_run=True)
        self.assertEqual(len(changes), 2)
        self.assertEqual(api.writes(), [])

    def test_repository_languages_load_without_english(self):
        locales = asc_store.load_locales()
        self.assertNotIn("en-US", locales)
        self.assertIn("de-DE", locales)
        self.assertTrue(all(set(t) == set(asc_store.LOCALE_TEXTS) for t in locales.values()))


class Check(unittest.TestCase):
    def complete(self):
        api = scripted(review_detail={"id": "rd1", "attributes": {"contactFirstName": "A", "contactLastName": "B",
                                                                   "contactPhone": "1", "contactEmail": "e", "notes": "n"}},
                       price={"id": "ps1"}, availability={"id": "av1"})
        api.on("GET", "/appInfoLocalizations/iloc", {"data": {"attributes": {"name": "Grove Duel", "subtitle": "s", "privacyPolicyUrl": "u"}}})
        api.on("GET", "/appInfos/info1?include=primaryCategory", {"data": {"relationships": {"primaryCategory": {"data": {"id": "GAMES"}}}}})
        api.on("GET", "/appInfos/info1/ageRatingDeclaration", {"data": {"id": "age1", "attributes": dict(RATING)}})
        api.on("GET", "/apps/%s" % APP, {"data": {"attributes": {"contentRightsDeclaration": "USES_THIRD_PARTY_CONTENT"}}})
        api.on("GET", "/apps/%s/appStoreVersions?filter[platform]=IOS&limit=10" % APP,
               {"data": [{"id": "ver1", "attributes": {"appVersionState": "PREPARE_FOR_SUBMISSION", "versionString": "1.0.0",
                                                        "copyright": "2026 Someone", "releaseType": "MANUAL"}}]})
        api.on("GET", "/appStoreVersions/ver1/build", {"data": {"id": "b10"}})
        api.on("GET", "/appStoreVersionLocalizations/vloc", {"data": {"attributes": {"description": "d", "keywords": "k", "supportUrl": "u"}}})
        shots = {"data": [{"id": "s%d" % i, "attributes": {"assetDeliveryState": {"state": "COMPLETE"}}} for i in range(5)]}
        api.on("GET", "/appStoreVersionLocalizations/vloc/appScreenshotSets",
               {"data": [{"id": "setP", "attributes": {"screenshotDisplayType": "APP_IPHONE_67"}},
                         {"id": "setT", "attributes": {"screenshotDisplayType": "APP_IPAD_PRO_3GEN_129"}}]})
        api.on("GET", "/appScreenshotSets/setP/appScreenshots", shots)
        api.on("GET", "/appScreenshotSets/setT/appScreenshots", shots)
        return api

    def test_complete_record_has_nothing_missing(self):
        self.assertEqual(asc_store.check(self.complete(), APP, listing()), [])

    def test_missing_build_and_ipad_shots_are_named(self):
        api = self.complete()
        api.on("GET", "/appStoreVersions/ver1/build", {"data": None})
        api.on("GET", "/appScreenshotSets/setT/appScreenshots", {"data": []})
        missing = asc_store.check(api, APP, listing())
        self.assertTrue(any("build" in m for m in missing))
        self.assertTrue(any("APP_IPAD_PRO_3GEN_129" in m for m in missing))

    def test_age_rating_that_differs_from_the_file_is_named(self):
        api = self.complete()
        api.on("GET", "/appInfos/info1/ageRatingDeclaration",
               {"data": {"id": "age1", "attributes": dict(RATING, violenceCartoonOrFantasy=None)}})
        missing = asc_store.check(api, APP, listing())
        self.assertEqual([m for m in missing if "age rating" in m], ["age rating differs from app-store.json: violenceCartoonOrFantasy"])

    def test_an_unanswered_new_age_rating_question_is_named(self):
        api = self.complete()
        api.on("GET", "/appInfos/info1/ageRatingDeclaration",
               {"data": {"id": "age1", "attributes": dict(RATING, brandNewQuestion=None)}})
        missing = asc_store.check(api, APP, listing())
        self.assertTrue(any("brandNewQuestion" in m for m in missing), missing)

    def test_a_price_that_is_not_free_is_named(self):
        api = self.complete()
        api.on("GET", "/appPriceSchedules/ps1/manualPrices?include=appPricePoint&fields[appPricePoints]=customerPrice&limit=50",
               {"data": [], "included": []})
        self.assertTrue(any("price" in m for m in asc_store.check(api, APP, listing())))

    def test_an_excluded_territory_that_is_on_sale_is_named(self):
        api = self.complete()
        api.on("GET", "/v2/appAvailabilities/av1/territoryAvailabilities?include=territory&limit=200",
               {"data": [{"attributes": {"available": True}, "relationships": {"territory": {"data": {"id": t}}}} for t in ("USA", "CHN")]})
        self.assertTrue(any("CHN" in m for m in asc_store.check(api, APP, listing())))

    def test_missing_contact_is_named_without_values(self):
        api = self.complete()
        api.on("GET", "/appStoreVersions/ver1/appStoreReviewDetail", {"data": {"id": "rd1", "attributes": {"notes": "n"}}})
        missing = asc_store.check(api, APP, listing())
        self.assertTrue(any("App Review contact" in m for m in missing))


class Contact(unittest.TestCase):
    def test_missing_file_is_none_and_partial_file_names_only_the_key(self):
        self.assertIsNone(asc_store.load_contact("/nonexistent/review-contact.env"))
        with tempfile.NamedTemporaryFile("w", suffix=".env", delete=False) as handle:
            handle.write("REVIEW_FIRST_NAME=Ada\nREVIEW_PHONE=+97699112233\n")
        try:
            with self.assertRaises(asc_store.StoreError) as raised:
                asc_store.load_contact(handle.name)
            self.assertIn("REVIEW_LAST_NAME", str(raised.exception))
            self.assertNotIn("+976", str(raised.exception))
        finally:
            os.unlink(handle.name)

    def test_a_contact_file_others_can_read_is_refused(self):
        with tempfile.NamedTemporaryFile("w", suffix=".env", delete=False) as handle:
            handle.write("REVIEW_FIRST_NAME=Ada\nREVIEW_LAST_NAME=Tester\nREVIEW_PHONE=1\nREVIEW_EMAIL=a@b.c\n")
        os.chmod(handle.name, 0o644)
        try:
            with self.assertRaises(asc_store.StoreError) as raised:
                asc_store.load_contact(handle.name)
            self.assertIn("chmod 600", str(raised.exception))
        finally:
            os.unlink(handle.name)

    def test_quoted_values_and_comments(self):
        with tempfile.NamedTemporaryFile("w", suffix=".env", delete=False) as handle:
            handle.write('# contact\nREVIEW_FIRST_NAME="Ada"\nREVIEW_LAST_NAME=Tester\nREVIEW_PHONE=+976 9911 2233\nREVIEW_EMAIL=ada@example.com\n')
        try:
            contact = asc_store.load_contact(handle.name)
            self.assertEqual(contact["REVIEW_FIRST_NAME"], "Ada")
            self.assertEqual(contact["REVIEW_PHONE"], "+976 9911 2233")
        finally:
            os.unlink(handle.name)


def write_png(path, width, height):
    """A tiny valid PNG whose header says width x height (only the header's size is read)."""
    import struct, zlib
    raw = b"\x00" + b"\x00\x00\x00" * 1
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xffffffff)
    with open(path, "wb") as handle:
        handle.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))


class Screenshots(unittest.TestCase):
    def folder(self, iphone=(2796, 1290), ipad=(2732, 2048), count=3):
        root = tempfile.mkdtemp()
        for kind, size in (("iphone", iphone), ("ipad", ipad)):
            os.makedirs(os.path.join(root, kind))
            for i in range(count):
                write_png(os.path.join(root, kind, "%d.png" % i), *size)
        return root

    def api(self, existing=()):
        api = scripted()
        api.on("GET", "/appStoreVersionLocalizations/vloc/appScreenshotSets",
               {"data": [{"id": "setP", "attributes": {"screenshotDisplayType": "APP_IPHONE_67"}}]})
        api.on("GET", "/appScreenshotSets/setP/appScreenshots", {"data": [{"id": x} for x in existing]})
        api.uploads = []
        api.put_raw = lambda url, headers, data: api.uploads.append((url, len(data)))
        original = api.try_call

        def call(method, path, body=None):
            if method == "POST" and path == "/appScreenshots":
                api.calls.append((method, path, body))
                return 201, {"data": {"id": "shot%d" % len(api.calls), "attributes": {"uploadOperations": [
                    {"method": "PUT", "url": "https://upload/%d" % len(api.calls), "offset": 0,
                     "length": body["data"]["attributes"]["fileSize"], "requestHeaders": []}]}}}
            if method == "GET" and path.startswith("/appScreenshots/"):
                api.calls.append((method, path, body))
                return 200, {"data": {"attributes": {"assetDeliveryState": {"state": "COMPLETE"}}}}
            return original(method, path, body)
        api.try_call = call
        return api

    def test_screenshots_replace_existing_set(self):
        api = self.api(existing=("old1", "old2"))
        asc_store.screenshots(api, APP, self.folder(), sleep=lambda s: None)
        deletes = [p for (m, p, _) in api.calls if m == "DELETE"]
        self.assertEqual(deletes, ["/appScreenshots/old1", "/appScreenshots/old2"])
        posts = [b for (m, p, b) in api.calls if m == "POST" and p == "/appScreenshots"]
        self.assertEqual(len(posts), 6)
        self.assertEqual(len(api.uploads), 6)
        commits = [b for (m, p, b) in api.calls if m == "PATCH" and p.startswith("/appScreenshots/")]
        self.assertEqual(len(commits), 6)
        self.assertTrue(all(c["data"]["attributes"]["uploaded"] and len(c["data"]["attributes"]["sourceFileChecksum"]) == 32 for c in commits))
        created_sets = [b for (m, p, b) in api.calls if m == "POST" and p == "/appScreenshotSets"]
        self.assertEqual([s["data"]["attributes"]["screenshotDisplayType"] for s in created_sets], ["APP_IPAD_PRO_3GEN_129"])

    def test_wrong_size_is_refused_before_any_upload(self):
        api = self.api()
        with self.assertRaises(asc_store.StoreError) as raised:
            asc_store.screenshots(api, APP, self.folder(iphone=(2868, 1320)), sleep=lambda s: None)
        self.assertIn("2796x1290", str(raised.exception))
        self.assertEqual(api.writes(), [])

    def test_too_few_shots_is_refused(self):
        api = self.api()
        with self.assertRaises(asc_store.StoreError):
            asc_store.screenshots(api, APP, self.folder(count=2), sleep=lambda s: None)
        self.assertEqual(api.writes(), [])

    def test_failed_processing_is_reported(self):
        api = self.api()
        original = api.try_call

        def failing(method, path, body=None):
            if method == "GET" and path.startswith("/appScreenshots/"):
                return 200, {"data": {"attributes": {"assetDeliveryState": {"state": "FAILED"}}}}
            return original(method, path, body)
        api.try_call = failing
        with self.assertRaises(asc_store.StoreError) as raised:
            asc_store.screenshots(api, APP, self.folder(), sleep=lambda s: None)
        self.assertIn("failed", str(raised.exception))


class AttachAndSubmit(unittest.TestCase):
    def test_attach_requires_a_valid_build(self):
        builds = "/builds?filter[app]=%s&filter[version]=10&limit=1" % APP
        api = scripted().on("GET", builds, {"data": [{"id": "b10", "attributes": {"processingState": "PROCESSING"}}]})
        with self.assertRaises(asc_store.StoreError):
            asc_store.attach(api, APP, "10")
        self.assertEqual(api.writes(), [])
        api.on("GET", builds, {"data": [{"id": "b10", "attributes": {"processingState": "VALID"}}]})
        asc_store.attach(api, APP, "10")
        self.assertIn(("PATCH", "/appStoreVersions/ver1/relationships/build", {"data": {"type": "builds", "id": "b10"}}), api.calls)

    def test_submit_needs_privacy_confirmation(self):
        api = scripted()
        with self.assertRaises(asc_store.StoreError) as raised:
            asc_store.submit(api, APP, listing(), privacy_confirmed=False)
        self.assertIn("App Privacy", str(raised.exception))
        self.assertEqual(api.writes(), [])

    def test_submit_refuses_when_check_finds_gaps(self):
        api = scripted().on("GET", "/reviewSubmissions?filter[app]=%s&filter[platform]=IOS&filter[state]=READY_FOR_REVIEW" % APP, {"data": []})
        original = asc_store.check
        asc_store.check = lambda *_: ["no build attached"]
        try:
            with self.assertRaises(asc_store.StoreError) as raised:
                asc_store.submit(api, APP, listing(), privacy_confirmed=True)
        finally:
            asc_store.check = original
        self.assertIn("no build attached", str(raised.exception))
        self.assertEqual(api.writes(), [])

    def test_submit_creates_item_and_submits(self):
        api = scripted().on("GET", "/reviewSubmissions?filter[app]=%s&filter[platform]=IOS&filter[state]=READY_FOR_REVIEW" % APP, {"data": []})
        original = asc_store.check
        asc_store.check = lambda *_: []
        try:
            asc_store.submit(api, APP, listing(), privacy_confirmed=True)
        finally:
            asc_store.check = original
        writes = api.writes()
        self.assertEqual([(m, p) for (m, p, _) in writes[:2]], [("POST", "/reviewSubmissions"), ("POST", "/reviewSubmissionItems")])
        self.assertEqual(writes[0][2]["data"]["attributes"], {"platform": "IOS"})
        self.assertEqual(writes[2][0], "PATCH")
        self.assertEqual(writes[2][2]["data"]["attributes"], {"submitted": True})

    def test_submit_resumes_a_submission_that_already_holds_this_version(self):
        # A rerun after the item was added but "submitted" failed: only the PATCH is sent, and no editable version is needed.
        api = scripted(version_state="READY_FOR_REVIEW")
        api.on("GET", "/apps/%s/appStoreVersions?filter[platform]=IOS&limit=10" % APP,
               {"data": [{"id": "ver1", "attributes": {"appVersionState": "READY_FOR_REVIEW", "versionString": "1.0.0"}}]})
        api.on("GET", "/reviewSubmissions?filter[app]=%s&filter[platform]=IOS&filter[state]=READY_FOR_REVIEW" % APP, {"data": [{"id": "rs1"}]})
        api.on("GET", "/reviewSubmissions/rs1/items?include=appStoreVersion",
               {"data": [{"id": "it1", "relationships": {"appStoreVersion": {"data": {"type": "appStoreVersions", "id": "ver1"}}}}]})
        self.assertEqual(asc_store.submit(api, APP, listing(), privacy_confirmed=True), "rs1")
        self.assertEqual([(m, p) for (m, p, _) in api.writes()], [("PATCH", "/reviewSubmissions/rs1")])

    def test_submit_reuses_an_open_submission(self):
        api = scripted().on("GET", "/reviewSubmissions?filter[app]=%s&filter[platform]=IOS&filter[state]=READY_FOR_REVIEW" % APP, {"data": [{"id": "rs1"}]})
        api.on("GET", "/reviewSubmissions/rs1/items?include=appStoreVersion", {"data": []})
        original = asc_store.check
        asc_store.check = lambda *_: []
        try:
            self.assertEqual(asc_store.submit(api, APP, listing(), privacy_confirmed=True), "rs1")
        finally:
            asc_store.check = original
        self.assertNotIn("/reviewSubmissions", [p for (m, p, _) in api.writes() if m == "POST"])
        self.assertIn(("PATCH", "/reviewSubmissions/rs1"), [(m, p) for (m, p, _) in api.writes()])


if __name__ == "__main__":
    unittest.main()
