"""App Store Connect helper for Endless Mahjong: Big Tiles releases.

Reads ~/.appstoreconnect/endlessmahjong.env (ASC_KEY_ID, ASC_ISSUER_ID, ASC_APP_ID); never prints the key or token.

  python3 tools/asc.py builds                         list recent builds
  python3 tools/asc.py next-build                     print max(uploaded build numbers) + 1
  python3 tools/asc.py wait-valid <build> [--timeout 3600]
  python3 tools/asc.py set-notes <build> <text>       set TestFlight "What to Test" (en-US)
  python3 tools/asc.py store <command> ...             the App Store listing (see tools/asc_store.py)
  python3 tools/asc.py find-app                        look up the app record by bundle id and write ASC_APP_ID
                                                       into the env file (after Badral creates the record)
"""
import json, os, sys, time, urllib.request, urllib.error
import jwtlite

API_ROOT = "https://api.appstoreconnect.apple.com"
API = API_ROOT + "/v1"


BUNDLE_ID = "dev.badral.endlessmahjong"
ENV_PATH = os.path.expanduser("~/.appstoreconnect/endlessmahjong.env")


def load_env(require_app=True):
    path = ENV_PATH
    if not os.path.exists(path):
        sys.exit("missing %s (ASC_KEY_ID, ASC_ISSUER_ID, ASC_APP_ID)" % path)
    env = {}
    for line in open(path):
        if "=" in line:
            key, value = line.strip().split("=", 1)
            env[key] = value
    for key in ("ASC_KEY_ID", "ASC_ISSUER_ID") + (("ASC_APP_ID",) if require_app else ()):
        if not env.get(key):
            sys.exit("%s missing from %s" % (key, path))
    return env


class TransientError(Exception):
    """Network trouble, throttling or a 5xx: worth retrying while waiting for processing."""


def sign(env, now):
    key_path = os.path.expanduser("~/.appstoreconnect/private_keys/AuthKey_%s.p8" % env["ASC_KEY_ID"])
    return jwtlite.encode({"iss": env["ASC_ISSUER_ID"], "iat": int(now), "exp": int(now) + 1100, "aud": "appstoreconnect-v1"},
                          open(key_path).read(), "ES256", {"kid": env["ASC_KEY_ID"]})


class Api:
    """App Store Connect client; tokens live 1100 s, so they are renewed after 900 s."""
    RENEW_AFTER = 900

    def __init__(self, env):
        self.env = env
        self._token = None
        self._signed_at = None

    def token(self):
        now = time.time()
        if self._token is None or now - self._signed_at >= self.RENEW_AFTER:
            self._token = sign(self.env, now)
            self._signed_at = now
        return self._token

    def call(self, method, path, body=None):
        req = urllib.request.Request(API + path, method=method, data=json.dumps(body).encode() if body else None)
        req.add_header("Authorization", "Bearer " + self.token())
        req.add_header("Content-Type", "application/json")
        try:
            with urllib.request.urlopen(req, timeout=60) as response:
                text = response.read().decode()
                return json.loads(text) if text else {}
        except urllib.error.HTTPError as error:
            if error.code >= 500 or error.code == 429:
                raise TransientError("%s %s: HTTP %s" % (method, path, error.code))
            detail = error.read().decode()[:400] if error.fp else ""
            sys.exit("App Store Connect %s %s failed: %s %s" % (method, path, error.code, detail))
        except (urllib.error.URLError, TimeoutError, ConnectionError) as error:
            raise TransientError("%s %s: %s" % (method, path, error))

    def try_call(self, method, path, body=None):
        """Like call, but a 4xx comes back as (status, detail text) instead of exiting; 2xx is (status, json)."""
        url = (API_ROOT + path) if path.startswith("/v2/") else (API + path)
        req = urllib.request.Request(url, method=method, data=json.dumps(body).encode() if body is not None else None)
        req.add_header("Authorization", "Bearer " + self.token())
        req.add_header("Content-Type", "application/json")
        try:
            with urllib.request.urlopen(req, timeout=60) as response:
                text = response.read().decode()
                return response.status, (json.loads(text) if text else {})
        except urllib.error.HTTPError as error:
            if error.code >= 500 or error.code == 429:
                raise TransientError("%s %s: HTTP %s" % (method, path, error.code))
            # Kept whole: asc_store redacts personal data before it shortens the text for a message.
            return error.code, (error.read().decode()[:20000] if error.fp else "")
        except (urllib.error.URLError, TimeoutError, ConnectionError) as error:
            raise TransientError("%s %s: %s" % (method, path, error))

    def put_raw(self, url, headers, data):
        """Uploads one screenshot chunk to Apple's asset storage (a pre-signed URL; no bearer token)."""
        req = urllib.request.Request(url, method="PUT", data=data)
        for header in headers:
            req.add_header(header["name"], header["value"])
        try:
            with urllib.request.urlopen(req, timeout=120) as response:
                response.read()
        except (urllib.error.URLError, TimeoutError, ConnectionError) as error:
            raise TransientError("asset upload: %s" % error)


def list_builds(api, app_id, limit=200):
    return api.call("GET", "/builds?filter[app]=%s&sort=-uploadedDate&limit=%d" % (app_id, limit)).get("data", [])


def next_build_number(builds):
    numbers = [int(b["attributes"]["version"]) for b in builds if str(b["attributes"].get("version", "")).isdigit()]
    return (max(numbers) if numbers else 0) + 1


def find_build(api, app_id, build):
    data = api.call("GET", "/builds?filter[app]=%s&filter[version]=%s&limit=1" % (app_id, build)).get("data", [])
    return data[0] if data else None


def build_state(api, app_id, build):
    found = find_build(api, app_id, build)
    return found["attributes"].get("processingState") if found else None


def wait_valid(api, app_id, build, timeout=3600, interval=60):
    start = time.monotonic()
    while True:
        try:
            state = build_state(api, app_id, build)
        except TransientError as error:
            print("retrying after transient error: %s" % error, file=sys.stderr)
            state = None
        if state == "VALID":
            return True, state
        if state in ("FAILED", "INVALID"):
            return False, state
        if time.monotonic() - start >= timeout:
            return False, "TIMEOUT"
        time.sleep(interval)


def set_notes(api, app_id, build, text):
    found = find_build(api, app_id, build)
    if not found:
        sys.exit("build %s not found" % build)
    existing = api.call("GET", "/builds/%s/betaBuildLocalizations" % found["id"]).get("data", [])
    english = [x for x in existing if x["attributes"].get("locale") == "en-US"]
    if english:
        api.call("PATCH", "/betaBuildLocalizations/%s" % english[0]["id"],
                {"data": {"type": "betaBuildLocalizations", "id": english[0]["id"], "attributes": {"whatsNew": text}}})
    else:
        api.call("POST", "/betaBuildLocalizations",
                {"data": {"type": "betaBuildLocalizations", "attributes": {"locale": "en-US", "whatsNew": text},
                          "relationships": {"build": {"data": {"type": "builds", "id": found["id"]}}}}})


def find_app(api, bundle_id=BUNDLE_ID):
    data = api.call("GET", "/apps?filter[bundleId]=%s&limit=2" % bundle_id).get("data", [])
    exact = [a for a in data if a["attributes"].get("bundleId") == bundle_id]
    return exact[0]["id"] if exact else None


def write_app_id(path, app_id):
    lines = [l for l in open(path).read().splitlines() if not l.startswith("ASC_APP_ID=")]
    lines.append("ASC_APP_ID=%s" % app_id)
    with open(path, "w") as handle:
        handle.write("\n".join(lines) + "\n")
    os.chmod(path, 0o600)


def main(argv):
    if len(argv) < 2:
        sys.exit(__doc__)
    if argv[1] == "find-app":
        app_id = find_app(Api(load_env(require_app=False)))
        if not app_id:
            sys.exit("no App Store Connect app with bundle id %s yet" % BUNDLE_ID)
        write_app_id(ENV_PATH, app_id)
        print("ASC_APP_ID set (%s)" % app_id)
        return
    env = load_env()
    api = Api(env)
    app = env["ASC_APP_ID"]
    command = argv[1]
    if command == "store":
        import asc_store
        try:
            sys.exit(asc_store.main(api, app, argv[2:]))
        except TransientError as error:
            sys.exit("App Store Connect is unreachable or busy (%s); run the same command again" % error)
    if command == "builds":
        for build in list_builds(api, app, 20):
            a = build["attributes"]
            print(a["version"], a.get("processingState"), a.get("uploadedDate"))
    elif command == "next-build":
        print(next_build_number(list_builds(api, app)))
    elif command == "wait-valid":
        timeout = int(argv[argv.index("--timeout") + 1]) if "--timeout" in argv else 3600
        ok, state = wait_valid(api, app, argv[2], timeout=timeout)
        print(state)
        sys.exit(0 if ok else 1)
    elif command == "set-notes":
        set_notes(api, app, argv[2], argv[3])
        print("notes set")
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv)
