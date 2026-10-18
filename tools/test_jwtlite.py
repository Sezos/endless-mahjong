import unittest
from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import ec, rsa
import jwtlite


def pem(key):
    return key.private_bytes(serialization.Encoding.PEM, serialization.PrivateFormat.PKCS8,
                             serialization.NoEncryption()).decode()


class Jwt(unittest.TestCase):
    def test_es256_round_trip_with_key_id(self):
        key = ec.generate_private_key(ec.SECP256R1())
        token = jwtlite.encode({"iss": "i", "exp": 5}, pem(key), "ES256", {"kid": "K1"})
        self.assertEqual(jwtlite.header(token), {"alg": "ES256", "typ": "JWT", "kid": "K1"})
        self.assertEqual(jwtlite.verify(token, key.public_key(), "ES256"), {"iss": "i", "exp": 5})
        self.assertEqual(len(jwtlite._unb64(token.split(".")[2])), 64, "raw r||s, not DER")

    def test_rs256_round_trip(self):
        key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
        token = jwtlite.encode({"scope": "s"}, pem(key), "RS256", {"kid": "k"})
        self.assertEqual(jwtlite.verify(token, key.public_key(), "RS256"), {"scope": "s"})

    def test_tampered_payload_fails_verification(self):
        key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
        head, _, signature = jwtlite.encode({"a": 1}, pem(key), "RS256").split(".")
        forged = head + "." + jwtlite._b64(b'{"a":2}') + "." + signature
        with self.assertRaises(InvalidSignature):
            jwtlite.verify(forged, key.public_key(), "RS256")

    def test_unknown_algorithm_is_refused(self):
        key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
        with self.assertRaises(ValueError):
            jwtlite.encode({}, pem(key), "HS256")


if __name__ == "__main__":
    unittest.main()
