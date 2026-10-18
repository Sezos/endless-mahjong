import unittest
from unittest import mock
import asc

class NextBuild(unittest.TestCase):
    def test_next_build_uses_global_max(self):
        builds = [{"attributes": {"version": "2"}}, {"attributes": {"version": "11"}}, {"attributes": {"version": "3"}}]
        self.assertEqual(asc.next_build_number(builds), 12)

    def test_first_upload_is_build_one(self):
        self.assertEqual(asc.next_build_number([]), 1)

    def test_non_numeric_versions_are_ignored(self):
        builds = [{"attributes": {"version": "1.2.3"}}, {"attributes": {"version": "4"}}]
        self.assertEqual(asc.next_build_number(builds), 5)

class WaitValid(unittest.TestCase):
    def test_wait_valid_reports_invalid(self):
        states = iter(["PROCESSING", "INVALID"])
        with mock.patch.object(asc, "build_state", side_effect=lambda *_: next(states)), mock.patch.object(asc.time, "sleep"):
            ok, state = asc.wait_valid("tok", "app", "7", timeout=100, interval=1)
        self.assertFalse(ok)
        self.assertEqual(state, "INVALID")

    def test_wait_valid_times_out(self):
        with mock.patch.object(asc, "build_state", return_value=None), mock.patch.object(asc.time, "sleep"), \
             mock.patch.object(asc.time, "monotonic", side_effect=[0, 50, 101]):
            ok, state = asc.wait_valid("tok", "app", "7", timeout=100, interval=1)
        self.assertFalse(ok)
        self.assertEqual(state, "TIMEOUT")

    def test_wait_valid_succeeds(self):
        with mock.patch.object(asc, "build_state", return_value="VALID"), mock.patch.object(asc.time, "sleep"):
            self.assertEqual(asc.wait_valid("tok", "app", "7", timeout=100, interval=1), (True, "VALID"))

    def test_wait_valid_survives_transient_network_errors(self):
        outcomes = iter([asc.TransientError("timeout"), asc.TransientError("503"), "VALID"])
        def state(*_):
            value = next(outcomes)
            if isinstance(value, Exception):
                raise value
            return value
        with mock.patch.object(asc, "build_state", side_effect=state), mock.patch.object(asc.time, "sleep"):
            self.assertEqual(asc.wait_valid("api", "app", "7", timeout=100, interval=1), (True, "VALID"))

class Tokens(unittest.TestCase):
    def test_token_is_renewed_before_it_expires_during_a_long_wait(self):
        api = asc.Api({"ASC_KEY_ID": "K", "ASC_ISSUER_ID": "I", "ASC_APP_ID": "1"})
        clock = [1000.0]
        with mock.patch.object(asc.time, "time", side_effect=lambda: clock[0]), \
             mock.patch.object(asc, "sign", side_effect=lambda env, now: "token-%d" % now) as sign:
            first = api.token()
            clock[0] += 600
            self.assertEqual(api.token(), first, "a fresh token is reused")
            clock[0] += 400
            self.assertNotEqual(api.token(), first, "a token older than 15 minutes is replaced")
        self.assertEqual(sign.call_count, 2)

class Requests(unittest.TestCase):
    def test_server_errors_and_timeouts_are_transient(self):
        import urllib.error
        api = asc.Api({"ASC_KEY_ID": "K", "ASC_ISSUER_ID": "I", "ASC_APP_ID": "1"})
        with mock.patch.object(asc, "sign", return_value="t"):
            for error in (urllib.error.URLError("down"), TimeoutError(),
                          urllib.error.HTTPError("u", 503, "busy", {}, None), urllib.error.HTTPError("u", 429, "slow", {}, None)):
                with mock.patch.object(asc.urllib.request, "urlopen", side_effect=error):
                    with self.assertRaises(asc.TransientError):
                        api.call("GET", "/builds")

    def test_client_errors_stop_the_release(self):
        import io, urllib.error
        api = asc.Api({"ASC_KEY_ID": "K", "ASC_ISSUER_ID": "I", "ASC_APP_ID": "1"})
        error = urllib.error.HTTPError("u", 403, "forbidden", {}, io.BytesIO(b"no access"))
        with mock.patch.object(asc, "sign", return_value="t"), mock.patch.object(asc.urllib.request, "urlopen", side_effect=error):
            with self.assertRaises(SystemExit):
                api.call("GET", "/builds")

if __name__ == "__main__":
    unittest.main()
