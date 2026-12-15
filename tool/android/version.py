"""Reserve one Android version code per build on the shared Linux builder."""

import fcntl
import os
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path

KST = timezone(timedelta(hours=9))
name, override = sys.argv[1:]
if override:
    name, raw_code = override.split("+")

gradle = Path(os.environ.get("GRADLE_USER_HOME") or Path.home() / ".gradle")
directory = gradle / "fate-defence"
directory.mkdir(parents=True, exist_ok=True)
state = directory / "last-version-code"
with (directory / "version.lock").open("a") as lock:
    fcntl.flock(lock, fcntl.LOCK_EX)
    today = datetime.now(KST).strftime("%y%m%d")
    base = int(today) * 1000
    last = int(state.read_text().strip()) if state.exists() else 219491704
    code = int(raw_code) if override else max(last, base) + 1
    if not base < code <= base + 999 or code <= last:
        sys.exit(f"Expected {today}001..{today}999 above {last}. Check the KST date and daily limit.")
    pending = state.with_suffix(".tmp")
    pending.write_text(f"{code}\n")
    pending.replace(state)
    print(f"{name}+{code}")
