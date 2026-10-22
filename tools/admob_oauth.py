"""One-time consent for the AdMob Reporting API (phase-2 brief section 4; Badral runs this once).

    tools/python.sh tools/admob_oauth.py

Needs ~/.config/endless-mahjong/admob-oauth-client.json: the Desktop OAuth client Badral downloads from Google
Cloud (steps in ClickUp). Opens Google's consent page in the browser, listens on 127.0.0.1 for the answer
(PKCE, scope admob.readonly), and writes ADMOB_CLIENT_ID, ADMOB_CLIENT_SECRET and ADMOB_REFRESH_TOKEN to
~/.config/endless-mahjong/admob-oauth.env (mode 600). Prints no secret. Then reads the publisher's account list
once to prove it works.
"""
import base64, hashlib, http.server, json, os, secrets, sys, threading, urllib.parse, urllib.request, webbrowser

CONFIG = os.path.expanduser("~/.config/endless-mahjong")
CLIENT = os.path.join(CONFIG, "admob-oauth-client.json")
OUT = os.path.join(CONFIG, "admob-oauth.env")
SCOPE = "https://www.googleapis.com/auth/admob.readonly"
AUTH = "https://accounts.google.com/o/oauth2/v2/auth"
TOKEN = "https://oauth2.googleapis.com/token"


def pkce():
    verifier = base64.urlsafe_b64encode(secrets.token_bytes(48)).rstrip(b"=").decode()
    challenge = base64.urlsafe_b64encode(hashlib.sha256(verifier.encode()).digest()).rstrip(b"=").decode()
    return verifier, challenge


def auth_url(client_id, redirect, challenge, state):
    return AUTH + "?" + urllib.parse.urlencode({
        "client_id": client_id, "redirect_uri": redirect, "response_type": "code", "scope": SCOPE,
        "access_type": "offline", "prompt": "consent", "code_challenge": challenge, "code_challenge_method": "S256",
        "state": state})


def load_client(path=CLIENT):
    with open(path) as handle:
        data = json.load(handle)
    info = data.get("installed") or data.get("web") or {}
    if not info.get("client_id") or not info.get("client_secret"):
        sys.exit("%s is not a Desktop OAuth client JSON (no client_id/client_secret)" % path)
    return info["client_id"], info["client_secret"]


def write_env(path, values):
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as handle:
        handle.write("".join("%s=%s\n" % kv for kv in values.items()))
    os.chmod(path, 0o600)


def main():
    if not os.path.exists(CLIENT):
        sys.exit("missing %s: download the Desktop OAuth client JSON there first (ClickUp task)" % CLIENT)
    client_id, client_secret = load_client()
    verifier, challenge = pkce()
    state = secrets.token_urlsafe(16)
    answer = {}

    class Handler(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            q = urllib.parse.parse_qs(urllib.parse.urlparse(self.path).query)
            answer.update({k: v[0] for k, v in q.items()})
            self.send_response(200)
            self.send_header("Content-Type", "text/plain; charset=utf-8")
            self.end_headers()
            self.wfile.write("Done. You can close this tab and go back to Terminal.".encode())

        def log_message(self, *_):
            pass

    server = http.server.HTTPServer(("127.0.0.1", 0), Handler)
    redirect = "http://127.0.0.1:%d" % server.server_port
    thread = threading.Thread(target=server.handle_request)
    thread.start()
    url = auth_url(client_id, redirect, challenge, state)
    print("Opening Google's consent page. If no browser opens, paste this address into one:\n" + url)
    webbrowser.open(url)
    thread.join(timeout=600)
    server.server_close()
    if answer.get("state") != state or "code" not in answer:
        sys.exit("no consent received (%s)" % answer.get("error", "timed out or state mismatch"))
    body = urllib.parse.urlencode({"code": answer["code"], "client_id": client_id, "client_secret": client_secret,
                                   "redirect_uri": redirect, "grant_type": "authorization_code",
                                   "code_verifier": verifier}).encode()
    with urllib.request.urlopen(urllib.request.Request(TOKEN, data=body), timeout=60) as response:
        tokens = json.load(response)
    if not tokens.get("refresh_token"):
        sys.exit("Google returned no refresh token; remove the app's access at myaccount.google.com and run again")
    write_env(OUT, {"ADMOB_CLIENT_ID": client_id, "ADMOB_CLIENT_SECRET": client_secret,
                    "ADMOB_REFRESH_TOKEN": tokens["refresh_token"]})
    req = urllib.request.Request("https://admob.googleapis.com/v1/accounts")
    req.add_header("Authorization", "Bearer " + tokens["access_token"])
    with urllib.request.urlopen(req, timeout=60) as response:
        accounts = json.load(response).get("account", [])
    print("Saved %s (mode 600). AdMob accounts visible: %d. The daily routine reads AdMob from tomorrow." % (OUT, len(accounts)))


if __name__ == "__main__":
    main()
