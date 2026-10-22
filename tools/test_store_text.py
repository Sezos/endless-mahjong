"""Validates store listing text in every language (brief §7, spec §10, D25 item 4).
Run: tools/python.sh -m unittest tools/test_store_text.py"""
import json, os, re, unittest

STORE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs", "store")
COMPETITORS = ("vita", "blast", "shanghai", "vigor", "microsoft", "arkadium")
BANNED = ("win ", "winning", "cash", "prize", "ad-free", "no ads", "train your brain", "memory", "doctor", "cure", "dementia",
          "alzheimer", "iq", "for kids", "children")
# The same rules in the listing languages (de, fr, es, pt-BR): ad-free, brain or memory, medical, kids, gambling wording.
BANNED_LOCAL = ("werbefrei", "ohne werbung", "keine werbung", "gehirn", "gedächtnis", "demenz", "kinder", "gewinn", "bargeld",
                "sans publicité", "sans pub", "aucune publicité", "cerveau", "mémoire", "démence", "enfants", "gagn", "argent",
                "sin anuncios", "sin publicidad", "cerebro", "memoria", "demencia", "niños", "ganar", "dinero", "premio",
                "sem anúncios", "sem publicidade", "sem propaganda", "cérebro", "memória", "demência", "crianças", "ganh",
                "dinheiro", "prêmio", "qi")
# Phase-2 brief rule 2.9 (Meta Personal Attributes, applied to store text, keywords and captions): describe the game,
# never the viewer's age, eyesight, memory or health; no cognitive or wellness claims; nothing that sounds like money
# or gambling; and "no countdown", never "no timer" or "no clock", because the app shows the time after a board.
RULE_2_9 = (
    # English
    "no timer", "no clock", "actually see", "people like you", "seniors", "over 60", "your eyes", "brain", "focus",
    "sharp", "stress", "anxiety", "sleep", "jackpot", "casino", "lottery", "earn", "payout", r"bet\b", r"spin\b",
    # German, French, Spanish, Portuguese: no-clock claims, "you really see", age words, wellness words
    "zeitdruck", "läuft eine uhr", "wirklich sieht", "senioren", "konzentration", "entspannt den kopf",
    "sans chrono", "pas de chrono", "d'horloge", "voit vraiment", "seniors", "personnes âgées", "concentration",
    "sin reloj", "ningún reloj", "ven de verdad", "mayores", "concentración", "estrés",
    "sem relógio", "há relógio", "enxerga de verdade", "idosos", "concentração", "estresse",
)
# What App Store Connect takes per language. en-US keeps its name and subtitle in app-store.json; every other language
# carries them as name.txt and subtitle.txt. Review notes are one text per version, not per language.
APP_STORE_FILES = ("description.txt", "keywords.txt", "promotional_text.txt", "whats_new.txt")
PLAY_FILES = ("title.txt", "short_description.txt", "full_description.txt", "release_notes.txt")
URLS = ("https://mahjong.badral.dev/terms.html", "https://mahjong.badral.dev/privacy.html")
# Apple 3.1.2: the description states the auto-renewal terms and links the policies, in each language.
SUBSCRIPTION_TERMS = {
    "en-US": ("renews automatically", "24 hours", "Terms of use", "Privacy policy"),
    "de-DE": ("verlängert sich automatisch", "24 Stunden", "Nutzungsbedingungen", "Datenschutzerklärung"),
    "fr-FR": ("renouvelle automatiquement", "24 heures", "Conditions d'utilisation", "Politique de confidentialité"),
    "es-ES": ("renueva automáticamente", "24 horas", "Condiciones de uso", "Política de privacidad"),
    "pt-BR": ("renovado automaticamente", "24 horas", "Termos de uso", "Política de privacidade"),
}
# The app is English-only until a listing proves its country (D25 item 4); every translated description says so.
MENUS_IN_ENGLISH = re.compile(r"Englisch|anglais|ingl[eé]s|inglês")


def read(*parts):
    with open(os.path.join(STORE, *parts), encoding="utf-8") as handle:
        return handle.read().strip()


def listing():
    with open(os.path.join(STORE, "app-store", "app-store.json"), encoding="utf-8") as handle:
        return json.load(handle)


def locales(store):
    """Language folders under docs/store/<store>, en-US first."""
    root = os.path.join(STORE, store)
    return sorted((n for n in os.listdir(root) if os.path.isdir(os.path.join(root, n))), key=lambda n: (n != "en-US", n))


def files_in(store, locale):
    return {n for n in os.listdir(os.path.join(STORE, store, locale)) if not n.startswith(".")}


def name_and_subtitle(locale, app_store_json):
    if locale == "en-US":
        return app_store_json["name"], app_store_json["subtitle"]
    return read("app-store", locale, "name.txt"), read("app-store", locale, "subtitle.txt")


def indexed_words(text):
    """The words Apple already indexes from a name or subtitle (accents kept, a plural s dropped)."""
    return {w.rstrip("s") for w in re.findall(r"[^\W\d_]+", text.lower())}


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
        self.listing = listing()

    def test_apple_limits(self):
        self.assertLessEqual(len(self.listing["name_fallback"]), 30)
        self.assertLessEqual(len(read("app-store", "en-US", "review_notes.txt")), 4000)
        for locale in locales("app-store"):
            name, subtitle = name_and_subtitle(locale, self.listing)
            self.assertLessEqual(len(name), 30, locale)
            self.assertLessEqual(len(subtitle), 30, locale)
            self.assertLessEqual(len(read("app-store", locale, "description.txt")), 4000, locale)
            self.assertLessEqual(len(read("app-store", locale, "promotional_text.txt")), 170, locale)
            self.assertLessEqual(len(read("app-store", locale, "whats_new.txt")), 4000, locale)
            keywords = read("app-store", locale, "keywords.txt")
            self.assertLessEqual(len(keywords.encode("utf-8")), 100, locale)
            self.assertNotIn(", ", keywords, locale + ": Apple counts spaces; separate keywords with bare commas")
            indexed = indexed_words(name + " " + subtitle)
            for keyword in keywords.lower().split(","):
                for word in keyword.split():
                    self.assertNotIn(word.rstrip("s"), indexed, "%s: %s repeats a word Apple already indexes" % (locale, keyword))

    def test_fixed_decisions(self):
        l = self.listing
        self.assertEqual((l["name"], l["subtitle"], l["release_type"]), ("Endless Mahjong: Big Tiles", "No countdown. Always solvable.", "MANUAL"))
        self.assertEqual(l["primary_category"], "GAMES")
        self.assertTrue(l["privacy_url"].startswith("https://mahjong.badral.dev/"))
        self.assertTrue(l["age_rating"]["advertising"], "the free game shows ads")
        self.assertEqual(l["age_rating"]["gamblingSimulated"], "NONE")

    def test_description_states_subscription_terms(self):
        for locale in locales("app-store"):
            self.assertIn(locale, SUBSCRIPTION_TERMS, locale + ": add its auto-renewal wording to SUBSCRIPTION_TERMS")
            text = read("app-store", locale, "description.txt")
            # Renewal wording is required only while a subscription is sold (Gold moved to 1.2, D24).
            sells_subscription = any(w in text.lower() for w in ("subscription", "abonnement", "suscripción", "assinatura"))
            for phrase in list(SUBSCRIPTION_TERMS[locale] if sells_subscription else []) + list(URLS):
                self.assertIn(phrase, text, "%s description lacks %r" % (locale, phrase))

    def test_review_notes_name_the_differences(self):
        notes = read("app-store", "en-US", "review_notes.txt")
        for phrase in ("Accessibility", "Open pairs", "Daily board", "2.5.18", "2.3.1(a)", "Restore purchases"):
            self.assertIn(phrase, notes)


class PlayText(unittest.TestCase):
    def test_play_limits(self):
        for locale in locales("play"):
            self.assertLessEqual(len(read("play", locale, "title.txt")), 30, locale)
            self.assertLessEqual(len(read("play", locale, "short_description.txt")), 80, locale)
            self.assertLessEqual(len(read("play", locale, "full_description.txt")), 4000, locale)
            self.assertTrue(0 < len(read("play", locale, "release_notes.txt")) <= 500, locale)


class LocalisedListings(unittest.TestCase):
    """D25 item 4: one listing per language in both stores, same files, same claims (docs/store/localised-listings.md)."""

    def test_every_language_has_the_same_files(self):
        self.assertEqual(locales("app-store"), locales("play"), "a language folder exists in one store only")
        self.assertEqual(locales("play")[0], "en-US")
        for locale in locales("play"):
            own = {"review_notes.txt"} if locale == "en-US" else {"name.txt", "subtitle.txt"}
            self.assertEqual(files_in("app-store", locale), set(APP_STORE_FILES) | own, locale)
            self.assertEqual(files_in("play", locale), set(PLAY_FILES), locale)

    def test_one_description_and_one_name_for_both_stores(self):
        l = listing()
        for locale in locales("play"):
            self.assertEqual(read("play", locale, "full_description.txt"), read("app-store", locale, "description.txt"),
                             locale + ": Play full description and App Store description differ")
            name, _ = name_and_subtitle(locale, l)
            self.assertEqual(read("play", locale, "title.txt"), name, locale + ": Play title and App Store name differ")
            self.assertTrue(name.startswith("Endless Mahjong"), name)

    def test_translations_describe_the_english_app(self):
        for locale in locales("play"):
            text = read("play", locale, "full_description.txt")
            self.assertIn('Open pairs', text, locale + ": quote the in-app label as the player sees it")
            if locale != "en-US":
                self.assertRegex(text, MENUS_IN_ENGLISH, locale + ": say that the menus are in English")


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
            for phrase in BANNED + BANNED_LOCAL:
                self.assertIsNone(re.search(r"\b%s" % re.escape(phrase), low), "%s contains '%s'" % (path, phrase.strip()))

    def test_rule_2_9_describe_the_game_not_the_viewer(self):
        for path, text in every_text():
            if path.endswith("review_notes.txt"):
                continue  # reviewer-facing, never shown to players
            low = text.lower()
            for phrase in RULE_2_9:
                self.assertIsNone(re.search(r"\b" + phrase if phrase[0].isalpha() else phrase, low), "%s contains '%s'" % (path, phrase))

    def test_no_personal_data(self):
        for path, text in every_text():
            # The public support alias (site, both stores) is the one address allowed; no personal ones.
            self.assertNotRegex(text.replace("mahjong@badral.dev", ""), r"[\w.+-]+@[\w-]+\.[\w.]+", path + " contains an email address")
            self.assertNotRegex(text, r"\+?\d[\d \-]{7,}\d", path + " contains a phone number")


class AdCopy(unittest.TestCase):
    """The paid-ad text (docs/ua/ad-copy.json) follows the same rules as the listings (rule 2.9)."""

    def test_ad_copy_follows_rule_2_9(self):
        path = os.path.join(STORE, "..", "ua", "ad-copy.json")
        with open(path, encoding="utf-8") as handle:
            copy = json.load(handle)
        for cid, c in copy["creatives"].items():
            self.assertLessEqual(len(c["headline"]), 40, cid)
            self.assertLessEqual(len(c["primary_text"]), 125, cid + ": Meta truncates primary text after 125 characters")
            text = " ".join(c.values()).lower()
            for phrase in RULE_2_9 + BANNED:
                self.assertIsNone(re.search(r"\b" + phrase if phrase[0].isalpha() else phrase, text), "%s contains '%s'" % (cid, phrase))
            for name in COMPETITORS:
                self.assertIsNone(re.search(r"\b%s\b" % name, text), "%s mentions %s" % (cid, name))


if __name__ == "__main__":
    unittest.main()
