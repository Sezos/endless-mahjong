"""Minimal JWT signing for the release tools (ES256 for App Store Connect, RS256 for Google Play).

Built only on the 'cryptography' package that macOS's own Python already has, so releases need no extra download.
"""
import base64, json
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec, padding, utils


def _b64(data):
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def _unb64(text):
    return base64.urlsafe_b64decode(text + "=" * (-len(text) % 4))


def _json(value):
    return json.dumps(value, separators=(",", ":")).encode()


def encode(claims, key_pem, algorithm, headers=None):
    if algorithm not in ("ES256", "RS256"):
        raise ValueError("unsupported JWT algorithm %s" % algorithm)
    header = {"alg": algorithm, "typ": "JWT"}
    header.update(headers or {})
    signing_input = (_b64(_json(header)) + "." + _b64(_json(claims))).encode()
    key = serialization.load_pem_private_key(key_pem.encode() if isinstance(key_pem, str) else key_pem, password=None)
    if algorithm == "ES256":
        r, s = utils.decode_dss_signature(key.sign(signing_input, ec.ECDSA(hashes.SHA256())))
        signature = r.to_bytes(32, "big") + s.to_bytes(32, "big")
    else:
        signature = key.sign(signing_input, padding.PKCS1v15(), hashes.SHA256())
    return signing_input.decode() + "." + _b64(signature)


def header(token):
    return json.loads(_unb64(token.split(".")[0]))


def verify(token, public_key, algorithm):
    """Returns the claims, or raises cryptography's InvalidSignature. Used by tests."""
    head, body, signature = token.split(".")
    data, raw = (head + "." + body).encode(), _unb64(signature)
    if algorithm == "ES256":
        der = utils.encode_dss_signature(int.from_bytes(raw[:32], "big"), int.from_bytes(raw[32:], "big"))
        public_key.verify(der, data, ec.ECDSA(hashes.SHA256()))
    else:
        public_key.verify(raw, data, padding.PKCS1v15(), hashes.SHA256())
    return json.loads(_unb64(body))
