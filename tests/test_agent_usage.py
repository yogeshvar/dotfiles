import importlib.machinery
import importlib.util
import os
import unittest
from datetime import datetime, timezone
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
loader = importlib.machinery.SourceFileLoader("agent_usage", os.path.join(ROOT, "bin", "agent-usage"))
spec = importlib.util.spec_from_loader("agent_usage", loader)
agent_usage = importlib.util.module_from_spec(spec)
loader.exec_module(agent_usage)

UTC = timezone.utc
NOW = datetime(2026, 12, 4, 20, 0, tzinfo=UTC)

GROK_BODY = {
    "config": {
        "currentPeriod": {
            "type": "USAGE_PERIOD_TYPE_WEEKLY",
            "start": "2026-11-27T21:34:56.532+00:00",
            "end": "2026-12-04T21:34:56.532+00:00",
        },
        "creditUsagePercent": 12.0,
        "productUsage": [
            {"product": "GrokBuild", "usagePercent": 10.0},
            {"product": "GrokVoice", "usagePercent": 2.0},
        ],
    }
}

CLAUDE_BODY = {
    "five_hour": {"utilization": 13.0, "resets_at": "2026-12-05T00:50:00+00:00"},
    "seven_day": {"utilization": 55.0, "resets_at": "2026-12-06T00:00:00+00:00"},
    "seven_day_sonnet": None,
    "seven_day_opus": None,
    "extra_usage": {"is_enabled": False, "utilization": 0.0},
}


def login(email, expires, key="secret-key"):
    return {
        "auth_mode": "oidc",
        "oidc_issuer": "https://auth.x.ai",
        "key": key,
        "email": email,
        "expires_at": expires,
        "refresh_token": "refresh",
    }


class GrokParseTests(unittest.TestCase):
    def test_billing_percent_products_and_period_end(self):
        parsed = agent_usage.parse_grok_billing(GROK_BODY)
        self.assertEqual(parsed["status"], "ok")
        self.assertEqual(parsed["percent"], 12.0)
        self.assertEqual(parsed["resets_at"], "2026-12-04T21:34:56.532+00:00")
        self.assertEqual(
            parsed["products"],
            [
                {"label": "Grok Build", "percent": 10.0},
                {"label": "Grok Voice", "percent": 2.0},
            ],
        )

    def test_pick_fresh_xai_key(self):
        doc = {
            "https://other.example/old": login("old@example.com", "2026-12-01T00:00:00Z", key="old"),
            "https://auth.x.ai::fresh": login("fresh@example.com", "2026-12-05T00:00:00Z", key="fresh"),
        }
        chosen = agent_usage.pick_grok_login(doc, NOW)
        self.assertEqual(chosen["key"], "fresh")
        self.assertEqual(chosen["email"], "fresh@example.com")
        self.assertFalse(chosen["expired"])

    def test_all_expired_is_marked(self):
        doc = {"https://auth.x.ai::a": login("a@example.com", "2026-12-01T00:00:00Z")}
        chosen = agent_usage.pick_grok_login(doc, NOW)
        self.assertTrue(chosen["expired"])


class ClaudeParseTests(unittest.TestCase):
    def test_windows_skip_null_model_buckets(self):
        parsed = agent_usage.parse_claude_usage(CLAUDE_BODY)
        self.assertEqual(parsed["status"], "ok")
        self.assertEqual(parsed["percent"], 55.0)
        self.assertEqual([meter["label"] for meter in parsed["meters"]], ["5h", "week"])
        self.assertEqual(parsed["meters"][0]["resets_at"], "2026-12-05T00:50:00+00:00")

    def test_includes_sonnet_when_present(self):
        body = dict(CLAUDE_BODY)
        body["seven_day_sonnet"] = {"utilization": 4.0, "resets_at": "2026-12-06T00:00:00+00:00"}
        parsed = agent_usage.parse_claude_usage(body)
        self.assertEqual([meter["label"] for meter in parsed["meters"]], ["5h", "week", "wk sonnet"])

    def test_statusline_rejects_stale_file(self):
        fresh = {
            "five_hour": {"used_percentage": 11, "resets_at": 1796431800},
            "seven_day": {"used_percentage": 54, "resets_at": 1796515200},
            "timestamp": int(NOW.timestamp() * 1000),
        }
        parsed = agent_usage.parse_statusline(fresh, NOW)
        self.assertEqual(parsed["source"], "statusline")
        self.assertEqual([meter["label"] for meter in parsed["meters"]], ["5h", "week"])
        stale = dict(fresh)
        stale["timestamp"] = int(NOW.timestamp() * 1000) - 16 * 60 * 1000
        self.assertIsNone(agent_usage.parse_statusline(stale, NOW))


class RenderTests(unittest.TestCase):
    def test_rows(self):
        grok = agent_usage.parse_grok_billing(GROK_BODY)
        grok["email"] = "a@example.com"
        claude = agent_usage.parse_claude_usage(CLAUDE_BODY)
        report = {
            "grok-a": grok,
            "grok-b": {"status": "signed-out", "detail": "signed out - run grok-b"},
            "claude": claude,
        }
        text = agent_usage.render(report, UTC)
        first = text.splitlines()[0]
        self.assertTrue(first.startswith("grok-a"))
        self.assertIn("a@example.com", first)
        self.assertIn("week", first)
        self.assertIn("12%", text)
        self.assertIn("Grok Build 10%", text)
        self.assertIn("Grok Voice 2%", text)
        self.assertIn("resets Fri 21:34", text)
        self.assertIn("signed out - run grok-b", text)
        self.assertIn("claude", text)
        self.assertIn("5h", text)
        self.assertIn("week", text)
        self.assertNotIn("secret", text)

    def test_public_json_drops_nothing_secret(self):
        row = agent_usage.parse_grok_billing(GROK_BODY)
        row["email"] = "a@example.com"
        row["key"] = "must-not-leak"
        published = agent_usage.public_report({"grok-a": row, "grok-b": row, "claude": row})
        self.assertNotIn("key", published["grok-a"])
        self.assertEqual(published["grok-a"]["email"], "a@example.com")
        self.assertEqual(published["grok-a"]["percent"], 12.0)

    def test_expired_login_uses_worker_login_of_same_account(self):
        import json
        import tempfile
        from pathlib import Path
        from unittest import mock

        with tempfile.TemporaryDirectory() as d:
            files = {"mine": ("a@example.com", "2026-12-04T19:00:00Z", "old"),
                     "w1": ("b@example.com", "2026-12-05T19:00:00Z", "wrong"),
                     "w2": ("a@example.com", "2026-12-05T19:00:00Z", "right")}
            for name, (email, expires, key) in files.items():
                Path(d, name).write_text(json.dumps({"https://auth.x.ai::x": {
                    "key": key, "email": email, "expires_at": expires, "refresh_token": "r", "auth_mode": "oidc"}}))
            with mock.patch.object(agent_usage, "worker_auth_paths", return_value=[Path(d, "w1"), Path(d, "w2")]), \
                 mock.patch.object(agent_usage, "http_json", return_value=(200, GROK_BODY)) as http:
                row = agent_usage.load_grok("grok-a", NOW, Path(d, "mine"))
                self.assertEqual(http.call_args[0][1]["authorization"], "Bearer right")
                self.assertEqual(row["percent"], 12.0)
            with mock.patch.object(agent_usage, "worker_auth_paths", return_value=[Path(d, "w1")]):
                self.assertEqual(agent_usage.load_grok("grok-a", NOW, Path(d, "mine"))["status"], "expired")


def codex_event(timestamp="2026-12-04T19:00:00Z", **limits):
    return {"timestamp": timestamp, "type": "event_msg",
            "payload": {"type": "token_count", "info": None, "rate_limits": limits}}


class CodexTests(unittest.TestCase):
    def test_resets_at_windows(self):
        row = agent_usage.parse_codex_limits(codex_event(
            primary={"used_percent": 20.0, "window_minutes": 300, "resets_at": 1796500800},
            secondary={"used_percent": 41.5, "window_minutes": 10080, "resets_at": 1796900000},
        ), NOW)
        self.assertEqual(row["source"], "session-log")
        self.assertEqual([m["label"] for m in row["meters"]], ["5h", "week"])
        self.assertEqual(row["percent"], 41.5)
        self.assertEqual(row["age_s"], 3600)

    def test_resets_in_seconds_from_line_time(self):
        row = agent_usage.parse_codex_limits(codex_event(
            primary={"used_percent": 9, "window_minutes": 300, "resets_in_seconds": 7200}), NOW)
        self.assertEqual(row["meters"][0]["resets_at"], "2026-12-04T21:00:00+00:00")
        self.assertEqual(row["meters"][0]["percent"], 9.0)

    def test_window_already_reset_reads_zero(self):
        row = agent_usage.parse_codex_limits(codex_event(
            primary={"used_percent": 80, "window_minutes": 300, "resets_in_seconds": 60}), NOW)
        self.assertEqual(row["meters"][0]["percent"], 0.0)

    def test_line_without_limits(self):
        self.assertIsNone(agent_usage.parse_codex_limits({"payload": {"type": "token_count"}}, NOW))
        self.assertIsNone(agent_usage.parse_codex_limits(codex_event(), NOW))

    def test_load_codex(self):
        import json
        import tempfile
        from pathlib import Path

        with tempfile.TemporaryDirectory() as d:
            home = Path(d)
            self.assertEqual(agent_usage.load_codex(NOW, home)["status"], "signed-out")
            (home / "auth.json").write_text("{}")
            self.assertIn("no usage", agent_usage.load_codex(NOW, home)["detail"])
            day = home / "sessions" / "2026" / "12" / "04"
            day.mkdir(parents=True)
            newest = codex_event(primary={"used_percent": 33, "window_minutes": 300, "resets_in_seconds": 9000})
            (day / "rollout-1.jsonl").write_text(
                json.dumps(codex_event(primary={"used_percent": 1, "window_minutes": 300, "resets_in_seconds": 9000}))
                + "\nnot json rate_limits\n" + json.dumps(newest) + "\n" + json.dumps({"type": "turn"}) + "\n")
            row = agent_usage.load_codex(NOW, home)
            self.assertEqual(row["status"], "ok")
            self.assertEqual(row["meters"][0]["percent"], 33.0)
            text = agent_usage.render({**{n: {"status": "error", "detail": "x"} for n in agent_usage.ACCOUNTS},
                                       "codex": row}, UTC)
            self.assertIn("codex      5h     33%", text)
            self.assertIn("last codex turn, 1h old", text)


class ClaudeWorkTests(unittest.TestCase):
    def load(self, token, reply=(None, None)):
        with mock.patch.object(agent_usage, "keychain_claude_token", return_value=token) as keychain, \
                mock.patch.object(agent_usage, "http_json", return_value=reply), \
                mock.patch.object(agent_usage, "_read_statusline", side_effect=AssertionError("personal file read")):
            row = agent_usage.load_claude_work(NOW)
        self.assertEqual(keychain.call_args.args[1], agent_usage.WORK_KEYCHAIN_SERVICE)
        return row

    def test_reads_work_login(self):
        self.assertNotEqual(agent_usage.WORK_KEYCHAIN_SERVICE, agent_usage.KEYCHAIN_SERVICE)
        self.assertEqual(self.load(("token", None), (200, CLAUDE_BODY))["percent"], 55.0)

    def test_problems_never_show_personal_numbers(self):
        self.assertEqual(self.load((None, "expired"))["status"], "expired")
        self.assertEqual(self.load((None, "signed out"))["status"], "signed-out")
        self.assertEqual(self.load(("token", None), (401, None))["status"], "signed-out")
        self.assertEqual(self.load(("token", None))["detail"], "unreachable")


if __name__ == "__main__":
    unittest.main()
