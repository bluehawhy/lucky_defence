import importlib.util
import os
from pathlib import Path
import unittest
from contextlib import nullcontext
from unittest.mock import MagicMock, patch

from fastapi.testclient import TestClient

spec = importlib.util.spec_from_file_location("lucky_api", Path(__file__).resolve().parents[1] / "api/main.py")
api = importlib.util.module_from_spec(spec)
spec.loader.exec_module(api)


class ReviewAccessTests(unittest.TestCase):
    # Isolated fixture only; never an operating credential.
    code = "TestOnlyCode0123456789abcdefghij"
    base = "/lucky_defence/auth/"

    def setUp(self):
        self.client = TestClient(api.app)
        self.cfg = dict(PLAY_REVIEW_ENABLED="1", PLAY_REVIEW_CODE=self.code)

    def test_default_off_and_missing_secret_fail_closed(self):
        for cfg in ({}, {"PLAY_REVIEW_ENABLED": "1"}, {"PLAY_REVIEW_CODE": self.code}):
            with patch.dict(os.environ, cfg, clear=True), patch.object(api, "db") as db:
                result = self.client.post(self.base + "review-login", json={"code": self.code})
                self.assertEqual(result.status_code, 404)
                db.assert_not_called()

    def test_bad_guess_counts_before_rejection_and_never_issues_session(self):
        conn = MagicMock()
        conn.execute.return_value.fetchone.return_value = (1,)
        with patch.dict(os.environ, self.cfg), patch.object(api, "db", side_effect=lambda: nullcontext(conn)):
            wrong = self.client.post(self.base + "review-login", json={"code": "notit"})
        self.assertEqual(wrong.status_code, 403)
        self.assertIn("ld_mail_limits", conn.execute.call_args.args[0])
        self.assertEqual(conn.execute.call_count, 2)

    def test_sign_in_has_no_smtp_or_existing_account_and_can_repeat(self):
        conn = MagicMock()
        conn.execute.return_value.fetchone.return_value = (42,)
        with patch.dict(os.environ, self.cfg), patch.object(api, "db", side_effect=lambda: nullcontext(conn)), patch.object(api, "send") as send:
            first = self.client.post(self.base + "review-login", json={"code": self.code})
            second = self.client.post(self.base + "review-login", json={"code": self.code})
            send.assert_not_called()
        self.assertEqual(first.status_code, 200)
        self.assertNotEqual(first.json()["device"], second.json()["device"])
        inserts = [call.args for call in conn.execute.call_args_list if "INSERT INTO ld_accounts" in call.args[0]]
        self.assertEqual(len(inserts), 2)
        self.assertNotEqual(inserts[0][1], inserts[1][1])
        for sql, (identity,) in inserts:
            self.assertNotIn("@", identity)
            self.assertTrue(identity.startswith(api.review_namespace(self.code)))
            self.assertNotIn("ON CONFLICT", sql)
        self.assertEqual(first.json()["email"], "Play review")

    def test_disable_or_rotate_revokes_review_status_and_gameplay(self):
        headers = {"Authorization": "Bearer " + ("A" * 43)}
        for p in ({}, dict(self.cfg, PLAY_REVIEW_CODE="AnotherCode0123456789abcdefghij")):
            conn = MagicMock()
            conn.execute.return_value.fetchone.return_value = (42, api.review_namespace(self.code) + "local")
            with patch.dict(os.environ, p, clear=True), patch.object(api, "db", side_effect=lambda: nullcontext(conn)):
                self.assertEqual(self.client.post(self.base+"status", headers=headers).status_code, 401)
                self.assertEqual(self.client.post(self.base+"profile", headers=headers, json={}).status_code, 401)

    def test_normal_status_and_email_validation_unchanged(self):
        conn = MagicMock()
        conn.execute.return_value.fetchone.return_value = (42, "person@example.com")
        headers = {"Authorization": "Bearer " + ("A" * 43)}
        with patch.dict(os.environ, {}, clear=True), patch.object(api, "db", side_effect=lambda: nullcontext(conn)):
            status = self.client.post(self.base+"status", headers=headers)
            ordinary = self.client.post(self.base+"email-link", json={"email": "person@example.com"})
            synthetic = self.client.post(self.base+"email-link", json={"email": "play-review:synthetic"})
        self.assertEqual(status.status_code, 200)
        self.assertFalse(status.json()["review"])
        self.assertEqual(ordinary.status_code, 503) # still requires SMTP
        self.assertEqual(synthetic.status_code, 422)

    def test_demo_deletion_is_scoped_to_authenticated_identity(self):
        identity = api.review_namespace(self.code) + "local"
        conn = MagicMock()
        conn.execute.return_value.fetchone.side_effect = [(identity,), (identity, 99)]
        headers = {"Authorization": "Bearer " + ("A" * 43)}
        with patch.dict(os.environ, self.cfg), patch.object(api, "db", side_effect=lambda: nullcontext(conn)):
            result = self.client.post(self.base+"delete-account", headers=headers, json={"confirm": True})
        self.assertEqual(result.status_code, 200)
        self.assertEqual(conn.execute.call_args.args[1], (99,))


if __name__ == "__main__":
    unittest.main()
