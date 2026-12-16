"""Inspect or submit a signed Fate Defence bundle to one existing closed track."""
import hashlib
import json
from pathlib import Path
import re
import sys
from urllib.parse import quote

from play import PACKAGE, ROOT, client

# The API lists default/open/internal aliases alongside custom closed tracks.
RESERVED = {"production", "open", "beta", "internal", "qa"}


def custom_closed(name):
    # No other form factors or special API aliases. "alpha" is closed on Play.
    return (isinstance(name, str) and name.casefold() not in RESERVED
            and re.fullmatch(r"[a-zA-Z0-9_.-]{1,100}", name) is not None
            and name not in {".", ".."})


def version_codes(track):
    return {str(code) for release in track.get("releases", [])
            for code in release.get("versionCodes", [])}


def select_track(tracks, track, anchor):
    if not custom_closed(track) or re.fullmatch(r"[1-9][0-9]{0,9}", anchor) is None:
        raise SystemExit("Choose an existing closed track and its currently assigned version code.")
    anchors = [t for t in tracks if custom_closed(t.get("track")) and anchor in version_codes(t)]
    if len(anchors) != 1 or anchors[0]["track"] != track:
        raise SystemExit("The approved anchor version does not identify the requested closed track uniquely.")
    if any(r["status"] in ("draft", "inProgress", "halted") for r in anchors[0].get("releases", [])):
        raise SystemExit("Closed track has a draft/staged/halted release. No changes made.")
    return anchors[0]


def process(call, mode, closed="", anchor="", bundle=None, report=print):
    edit = call("POST", ROOT, {})
    path = ROOT + "/" + quote(edit["id"], safe="")
    commit_attempted = False
    try:
        tracks = call("GET", path + "/tracks").get("tracks", [])
        if mode == "inspect":
            report(json.dumps([{
                "track": track["track"],
                "candidate_closed": bool(custom_closed(track.get("track"))),
                "releases": [{"status": r.get("status"), "versionCodes": r.get("versionCodes", [])}
                             for r in track.get("releases", [])],
            } for track in tracks], ensure_ascii=True))
            return
        current = select_track(tracks, closed, anchor)
        if mode == "preflight":
            report(f"Verified existing closed track {closed}, anchor {anchor}. No release edit was committed.")
            return
        version = bundle.with_name("version.txt").read_text().strip()
        if re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+(?:-[a-zA-Z0-9.-]+)?\+[1-9][0-9]{0,9}", version) is None:
            raise SystemExit("Invalid signed bundle version.")
        expected = version.rsplit("+", 1)[1]
        assigned = [int(code) for track in tracks for code in version_codes(track) if code.isdecimal()]
        if assigned and int(expected) <= max(assigned):
            raise SystemExit("Candidate must be higher than all Play track versions. Not uploaded.")
        payload = bundle.read_bytes()
        sha = hashlib.sha256(payload).hexdigest()
        uploaded = call("POST", "/upload" + path + "/bundles?uploadType=media", payload)
        if str(uploaded["versionCode"]) != expected or uploaded["sha256"].lower() != sha:
            raise SystemExit("Play returned a different version or SHA-256. No track edit committed.")
        release = {
            "versionCodes": [expected], "status": "completed", "name": version,
        }
        target = path + "/tracks/" + quote(current["track"], safe="")
        changed = call("PUT", target, {"track": closed, "releases": [release]})
        if changed.get("track") != closed or version_codes(changed) != {expected}:
            raise SystemExit("Play did not confirm the exact target/version. No edit committed.")
        # Never supersede an ongoing review of 005 or any other pending review.
        # Validate the exact edit before attempting the change.
        call("POST", path + ":validate")
        commit_attempted = True
        call("POST", path + ":commit?changesInReviewBehavior=ERROR_IF_IN_REVIEW")
        report(f"Play accepted submission for {PACKAGE}, closed track {closed}, {version}, SHA-256 {sha}. Tester availability is not yet verified.")
    finally:
        if not commit_attempted:
            try:
                call("DELETE", path)
            except (OSError, SystemExit):
                print("Temporary Play edit will expire automatically.", file=sys.stderr)


def main():
    mode, *args = sys.argv[1:]
    if mode == "inspect" and not args:
        return process(client(), mode)
    if mode not in {"preflight", "submit"} or len(args) != 2:
        raise SystemExit("Usage: play_closed.py inspect | (preflight|submit) CLOSED_TRACK ANCHOR_VERSION")
    return process(client(), mode, *args, bundle=Path("build/releases/fate_defence.aab"))


if __name__ == "__main__":
    main()
