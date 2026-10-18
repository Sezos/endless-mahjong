"""Validates store listing text (brief §7, spec §10). Run: tools/python.sh -m unittest tools/test_store_text.py"""
import json, os, re, unittest

STORE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs", "store")
COMPETITORS = ("vita", "blast", "shanghai", "vigor", "microsoft", "arkadium")
BANNED = ("win ", "winning", "cash", "prize", "ad-free", "no ads", "train your brain", "memory", "doctor", "cure", "dementia",
          "alzheimer", "iq", "for kids", "children")


def read(*parts):
    with open(os.path.join(STORE, *parts), encoding="utf-8") as handle:
        return handle.read().strip()


def every_text():
    out = []
    for root, _, files in os.walk(STORE):
        for name in files:
            if name.endswith((".txt", ".json")):
                with open(os.path.join(root, name), encoding="utf-8") as handle:
                    out.append((os.path.relpath(os.path.join(root, name), STORE), handle.read()))
    return out


class AppStoreText(unittest.TestCase):
    def setUp(self):
        with open(os.path.join(STORE, "app-store", "app-store.json"), encoding="utf-8") as handle:
            self.listing = json.load(handle)

    def test_apple_limits(self):
        l = self.listing
        self.assertLessEqual(len(l["name"]), 30)
        self.assertLessEqual(len(l["name_fallback"]), 30)
        self.assertLessEqual(len(l["subtitle"]), 30)
        self.assertLessEqual(len(read("app-store", "en-US", "description.txt")), 4000)
        self.assertLessEqual(len(read("app-store", "en-US", "promotional_text.txt")), 170)
        self.assertLessEqual(len(read("app-store", "en-US", "review_notes.txt")), 4000)
        keywords = read("app-store", "en-US", "keywords.txt")
        self.assertLessEqual(len(keywords.encode("utf-8")), 100)
        self.assertNotIn(", ", keywords, "Apple counts spaces; separate keywords with bare commas")
        indexed = set(re.findall(r"[a-z]+", (l["name"] + " " + l["subtitle"]).lower()))
        for keyword in keywords.lower().split(","):
            for word in keyword.split():
                self.assertNotIn(word.rstrip("s"), {w.rstrip("s") for w in indexed}, keyword + " repeats a word Apple already indexes")

    def test_fixed_decisions(self):
        l = self.listing
        self.assertEqual((l["name"], l["subtitle"], l["release_type"]), ("Endless Mahjong: Big Tiles", "No timer. Always solvable.", "MANUAL"))
        self.assertEqual(l["primary_category"], "GAMES")
        self.assertTrue(l["privacy_url"].startswith("https://mahjong.badral.dev/"))
        self.assertTrue(l["age_rating"]["advertising"], "the free game shows ads")
        self.assertEqual(l["age_rating"]["gamblingSimulated"], "NONE")

    def test_description_states_subscription_terms(self):
        text = read("app-store", "en-US", "description.txt")
        for phrase in ("renews automatically", "24 hours", "Terms of use", "Privacy policy"):
            self.assertIn(phrase, text)

    def test_review_notes_name_the_differences(self):
        notes = read("app-store", "en-US", "review_notes.txt")
        for phrase in ("Accessibility", "Open pairs", "Daily board", "2.5.18", "2.3.1(a)", "Restore purchases"):
            self.assertIn(phrase, notes)


class PlayText(unittest.TestCase):
    def test_play_limits(self):
        for locale in sorted(n for n in os.listdir(os.path.join(STORE, "play")) if os.path.isdir(os.path.join(STORE, "play", n))):
            self.assertLessEqual(len(read("play", locale, "title.txt")), 30)
            self.assertLessEqual(len(read("play", locale, "short_description.txt")), 80)
            self.assertLessEqual(len(read("play", locale, "full_description.txt")), 4000)
            self.assertTrue(0 < len(read("play", locale, "release_notes.txt")) <= 500)


class AllText(unittest.TestCase):
    def test_no_competitor_names(self):
        for path, text in every_text():
            low = text.lower()
            for name in COMPETITORS:
                self.assertIsNone(re.search(r"\b%s\b" % name, low), "%s mentions %s" % (path, name))

    def test_no_banned_phrases(self):
        for path, text in every_text():
            if path.endswith("review_notes.txt"):
                continue  # reviewer-facing; may quote policy terms
            low = text.lower()
            for phrase in BANNED:
                self.assertIsNone(re.search(r"\b%s" % re.escape(phrase), low), "%s contains '%s'" % (path, phrase.strip()))

    def test_no_personal_data(self):
        for path, text in every_text():
            # The public support alias (site, both stores) is the one address allowed; no personal ones.
            self.assertNotRegex(text.replace("mahjong@badral.dev", ""), r"[\w.+-]+@[\w-]+\.[\w.]+", path + " contains an email address")
            self.assertNotRegex(text, r"\+?\d[\d \-]{7,}\d", path + " contains a phone number")


if __name__ == "__main__":
    unittest.main()
