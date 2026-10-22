"""Run: tools/python.sh -m unittest tools/test_admob_oauth.py"""
import base64, hashlib, json, os, stat, sys, tempfile, unittest, urllib.parse

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import admob_oauth as A


class Consent(unittest.TestCase):
    def test_pkce_challenge_matches_the_verifier(self):
        v, c = A.pkce()
        self.assertEqual(c, base64.urlsafe_b64encode(hashlib.sha256(v.encode()).digest()).rstrip(b"=").decode())

    def test_auth_url_asks_read_only_offline_access(self):
        q = urllib.parse.parse_qs(urllib.parse.urlparse(A.auth_url("id", "http://127.0.0.1:5", "ch", "st")).query)
        self.assertEqual(q["scope"], ["https://www.googleapis.com/auth/admob.readonly"])
        self.assertEqual((q["access_type"], q["prompt"], q["code_challenge_method"]), (["offline"], ["consent"], ["S256"]))

    def test_env_file_is_private(self):
        path = os.path.join(tempfile.mkdtemp(), "x.env")
        A.write_env(path, {"A": "1"})
        self.assertEqual(stat.S_IMODE(os.stat(path).st_mode), 0o600)
        self.assertEqual(open(path).read(), "A=1\n")

    def test_desktop_client_json(self):
        path = os.path.join(tempfile.mkdtemp(), "c.json")
        json.dump({"installed": {"client_id": "i", "client_secret": "s"}}, open(path, "w"))
        self.assertEqual(A.load_client(path), ("i", "s"))


if __name__ == "__main__":
    unittest.main()
