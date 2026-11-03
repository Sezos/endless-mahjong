"""Checks the public site before it is published (tools/publish-site.sh runs this).

  tools/python.sh -m unittest tools/test_site.py           structure (always)
  EM_SITE_PUBLISH=1 tools/python.sh -m unittest tools/test_site.py   also: no placeholders left
"""
import json, os, re, unittest

SITE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "site")
PAGES = ("index.html", "privacy.html", "terms.html", "support.html", "how-it-works.html", "delete-data.html")
# Every SDK the app ships or will ship at launch must be named in the privacy policy (Play Data safety / App Privacy).
SDKS = ("AppLovin", "AdMob", "Unity Ads", "Singular", "Firebase Analytics", "Crashlytics")
BANNED = ("win cash", "prize", "ad-free", "no ads", "train your brain", "doctor", "Vita", "Blast", "Shanghai")
STORES = ("https://apps.apple.com/app/id6824193048", "https://play.google.com/store/apps/details?id=dev.badral.endlessmahjong")


def read(name):
    with open(os.path.join(SITE, name), encoding="utf-8") as handle:
        return handle.read()


class Site(unittest.TestCase):
    def test_pages_exist_and_link_each_other(self):
        for page in PAGES:
            text = read(page)
            self.assertIn('<meta name="viewport"', text, page)
            for target in ("/privacy.html", "/terms.html", "/support.html"):
                self.assertIn(target, text, "%s lacks a link to %s" % (page, target))

    def test_privacy_names_every_sdk(self):
        text = read("privacy.html")
        for sdk in SDKS:
            self.assertIn(sdk, text, "privacy policy does not name " + sdk)
        self.assertIn("not directed at children", text)

    def test_terms_cover_subscription_requirements(self):
        text = read("terms.html")
        for phrase in ("auto-renewing", "24 hours", "cancel"):
            self.assertIn(phrase, text)

    def test_no_banned_phrases(self):
        for page in PAGES:
            low = read(page).lower()
            for phrase in BANNED:
                self.assertNotIn(phrase.lower(), low, "%s contains '%s'" % (page, phrase))

    def test_home_links_both_stores(self):
        text = read("index.html")
        for url in STORES:
            self.assertIn('href="%s"' % url, text)
        for src in re.findall(r'<img src="/([^"]+)"', text):
            self.assertTrue(os.path.exists(os.path.join(SITE, src)), "missing " + src)
        self.assertNotIn("soon", text.lower())

    def test_config_is_valid_json_with_schema_1(self):
        with open(os.path.join(SITE, "config", "v1.json"), encoding="utf-8") as handle:
            self.assertEqual(json.load(handle)["schema"], 1)

    def test_emails_opt_out_of_cloudflare_obfuscation(self):
        # Cloudflare rewrites bare addresses into a script; reviewers without JavaScript would see "[email protected]".
        for page in PAGES:
            text = read(page)
            self.assertEqual(text.count("SUPPORT_EMAIL"), 2 * text.count("<!--email_off-->"), page)

    @unittest.skipUnless(os.environ.get("EM_SITE_PUBLISH"), "placeholders are checked at publish time")
    def test_no_placeholders_left(self):
        for page in PAGES:
            self.assertIsNone(re.search(r"SUPPORT_EMAIL|DEVELOPER_NAME|DATE_EFFECTIVE", read(page)), page)


if __name__ == "__main__":
    unittest.main()
