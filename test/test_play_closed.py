import hashlib
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tool/android"))
from urllib.parse import quote
from play_closed import ROOT, FATE_CLOSED_TRACK, process


def track(name, codes, status="completed"):
    return {"track": name, "releases": [{"status": status, "versionCodes": codes}]}


class ClosedPlayTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.bundle = Path(tmp.name) / "fate_defence.aab"
        self.bundle.write_bytes(b"test-aab")
        self.bundle.with_name("version.txt").write_text("0.1.0+261216007")
        self.tracks = [track("qa", ["261216005"]), track(FATE_CLOSED_TRACK, ["261216003"]),
                       track("beta", []), track("production", [])]
        self.calls = []
        self.commit_fail = False

    def play(self, method, path, payload=None):
        self.calls.append((method, path, payload))
        if path == ROOT:
            return {"id": "temporary"}
        if method == "GET":
            return {"tracks": self.tracks}
        if path.startswith("/upload"):
            return {"versionCode": 261216007, "sha256": hashlib.sha256(self.bundle.read_bytes()).hexdigest()}
        if method == "PUT":
            return payload
        if ":commit" in path and self.commit_fail:
            raise SystemExit("Changes already in review")
        return {}

    def submit(self, target=FATE_CLOSED_TRACK, anchor="261216003"):
        process(self.play, "submit", target, anchor, self.bundle, lambda _: None)

    def test_only_named_closed_track_is_changed_and_review_guard_is_exact(self):
        self.submit()
        updates = [(path, data) for method, path, data in self.calls if method == "PUT"]
        self.assertEqual([p for p, _ in updates], [ROOT + "/temporary/tracks/" + quote(FATE_CLOSED_TRACK, safe="")])
        self.assertEqual(updates[0][1]["releases"][0]["versionCodes"], ["261216007"])
        self.assertEqual([p for _, p, _ in self.calls if ":commit" in p],
                         [ROOT + "/temporary:commit?changesInReviewBehavior=ERROR_IF_IN_REVIEW"])

    def test_inspect_and_preflight_discard_without_committing(self):
        for mode in ("inspect", "preflight"):
            self.calls.clear()
            process(self.play, mode, FATE_CLOSED_TRACK, "261216003", report=lambda _: None)
            self.assertEqual([m for m, _, _ in self.calls], ["POST", "GET", "DELETE"])

    def test_mismatched_wrong_scope_or_non_unique_anchor_never_uploads(self):
        for name in ("qa", "production", "beta", "wear:closed-test", "other", "../closed-test"):
            self.calls.clear()
            with self.assertRaises(SystemExit):
                self.submit(name)
            self.assertEqual([m for m, _, _ in self.calls], ["POST", "GET", "DELETE"])
        self.tracks.append(track(FATE_CLOSED_TRACK, ["261216003"]))
        self.calls.clear()
        with self.assertRaises(SystemExit):
            self.submit()
        self.assertEqual([m for m, _, _ in self.calls], ["POST", "GET", "DELETE"])

    def test_draft_pending_closed_release_is_preserved(self):
        self.tracks[1] = track(FATE_CLOSED_TRACK, ["261216003"], "draft")
        with self.assertRaisesRegex(SystemExit, "draft/staged/halted"):
            self.submit()
        self.assertEqual([m for m, _, _ in self.calls], ["POST", "GET", "DELETE"])

    def test_existing_review_never_retried_with_override(self):
        self.commit_fail = True
        with self.assertRaisesRegex(SystemExit, "already in review"):
            self.submit()
        self.assertEqual(sum(":commit" in p for _, p, _ in self.calls), 1)

    def test_older_candidate_is_rejected_before_upload(self):
        self.bundle.with_name("version.txt").write_text("0.1.0+261216005")
        with self.assertRaisesRegex(SystemExit, "higher"):
            self.submit()
        self.assertEqual([m for m, _, _ in self.calls], ["POST", "GET", "DELETE"])
