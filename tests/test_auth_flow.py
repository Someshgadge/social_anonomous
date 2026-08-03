import json
import time
import unittest
import urllib.error
import urllib.request
import uuid

BASE_URL = "http://localhost:8000"


class AuthFlowTests(unittest.TestCase):
    def test_register_and_token_and_me_and_nearby(self):
        email = f"e2e_{uuid.uuid4().hex[:8]}@example.com"
        password = "password123"
        handle = f"handle_{uuid.uuid4().hex[:8]}"

        register_payload = json.dumps({
            "email": email,
            "password": password,
            "anonymous_handle": handle,
        }).encode("utf-8")
        register_req = urllib.request.Request(
            f"{BASE_URL}/api/auth/register",
            data=register_payload,
            headers={"Content-Type": "application/json"},
        )

        with urllib.request.urlopen(register_req) as response:
            self.assertEqual(response.status, 200)
            body = json.loads(response.read().decode("utf-8"))
            self.assertEqual(body["email"], email)
            self.assertEqual(body["anonymous_handle"], handle)

        login_payload = urllib.parse.urlencode({
            "username": email,
            "password": password,
        }).encode("utf-8")
        token_req = urllib.request.Request(
            f"{BASE_URL}/api/auth/token",
            data=login_payload,
            headers={"Content-Type": "application/x-www-form-urlencoded"},
        )

        with urllib.request.urlopen(token_req) as response:
            self.assertEqual(response.status, 200)
            token_body = json.loads(response.read().decode("utf-8"))
            self.assertIn("access_token", token_body)
            self.assertEqual(token_body["token_type"], "bearer")
            token = token_body["access_token"]

        me_req = urllib.request.Request(
            f"{BASE_URL}/api/users/me",
            headers={"Authorization": f"Bearer {token}"},
        )
        with urllib.request.urlopen(me_req) as response:
            self.assertEqual(response.status, 200)
            me_body = json.loads(response.read().decode("utf-8"))
            self.assertEqual(me_body["email"], email)

        nearby_req = urllib.request.Request(
            f"{BASE_URL}/api/users/nearby?radius=5.0",
            headers={"Authorization": f"Bearer {token}"},
        )
        with urllib.request.urlopen(nearby_req) as response:
            self.assertEqual(response.status, 200)
            nearby_body = json.loads(response.read().decode("utf-8"))
            self.assertIsInstance(nearby_body, list)

    def test_register_rejects_short_password(self):
        payload = json.dumps({
            "email": f"shortpass_{uuid.uuid4().hex[:8]}@example.com",
            "password": "pass12",
            "anonymous_handle": f"short_{uuid.uuid4().hex[:8]}",
        }).encode("utf-8")
        req = urllib.request.Request(
            f"{BASE_URL}/api/auth/register",
            data=payload,
            headers={"Content-Type": "application/json"},
        )

        with self.assertRaises(urllib.error.HTTPError) as cm:
            urllib.request.urlopen(req)

        self.assertEqual(cm.exception.code, 422)

    def test_bad_login_returns_401(self):
        email = f"bad_login_{uuid.uuid4().hex[:8]}@example.com"
        password = "password123"
        handle = f"bad_login_{uuid.uuid4().hex[:8]}"

        register_payload = json.dumps({
            "email": email,
            "password": password,
            "anonymous_handle": handle,
        }).encode("utf-8")
        register_req = urllib.request.Request(
            f"{BASE_URL}/api/auth/register",
            data=register_payload,
            headers={"Content-Type": "application/json"},
        )
        with urllib.request.urlopen(register_req):
            pass

        login_payload = urllib.parse.urlencode({
            "username": email,
            "password": "wrongpass",
        }).encode("utf-8")
        token_req = urllib.request.Request(
            f"{BASE_URL}/api/auth/token",
            data=login_payload,
            headers={"Content-Type": "application/x-www-form-urlencoded"},
        )

        with self.assertRaises(urllib.error.HTTPError) as cm:
            urllib.request.urlopen(token_req)

        self.assertEqual(cm.exception.code, 401)


if __name__ == "__main__":
    unittest.main()
