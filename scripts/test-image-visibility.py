#!/usr/bin/env python3
"""Exercise the logged-in feed down/up and validate rendered image visibility."""
from __future__ import annotations

import argparse
import json
import signal
import subprocess
import time
from pathlib import Path


def command(*parts: str) -> str:
    return subprocess.run(parts, check=True, text=True, capture_output=True).stdout


parser = argparse.ArgumentParser()
parser.add_argument("device")
parser.add_argument("app", type=Path)
parser.add_argument("--output", type=Path, default=Path("outputs/image-visibility"))
parser.add_argument("--timeout", type=float, default=45)
args = parser.parse_args()

bundle = "com.kleja.PinterestClean"
args.output.mkdir(parents=True, exist_ok=True)
command("xcrun", "simctl", "install", args.device, str(args.app))
container = Path(command("xcrun", "simctl", "get_app_container", args.device, bundle, "data").strip())
source = container / "Library/Application Support/PinterestClean/image-visibility.json"
source.unlink(missing_ok=True)

video = args.output / "scroll-visibility.mp4"
video.unlink(missing_ok=True)
recorder = subprocess.Popen(
    ["xcrun", "simctl", "io", args.device, "recordVideo", "--codec", "h264", str(video)],
    stdout=subprocess.DEVNULL,
    stderr=subprocess.DEVNULL,
)
try:
    output = command(
        "xcrun", "simctl", "launch", "--terminate-running-process", args.device,
        bundle, "-PinterestVisibilityProbe", "-PinterestFeedDump",
    )
    if bundle not in output:
        raise SystemExit("FAIL: simulator launch did not return the PinterestClean process")
    deadline = time.monotonic() + args.timeout
    while time.monotonic() < deadline and not source.exists():
        time.sleep(0.25)
    if not source.exists():
        raise SystemExit("FAIL: app did not emit image-visibility.json")
    destination = args.output / "image-visibility.json"
    destination.write_bytes(source.read_bytes())
    command("xcrun", "simctl", "io", args.device, "screenshot", str(args.output / "final.png"))
finally:
    recorder.send_signal(signal.SIGINT)
    try:
        recorder.wait(timeout=8)
    except subprocess.TimeoutExpired:
        recorder.terminate()

report = json.loads((args.output / "image-visibility.json").read_text())
if "/login" in report.get("url", ""):
    raise SystemExit("FAIL: embedded Pinterest session is logged out")
samples = report.get("samples", [])
if len(samples) < 6:
    raise SystemExit(f"FAIL: visibility probe emitted only {len(samples)} samples")
summary = report.get("summary", {})
failures = {
    key: int(summary.get(key, 0))
    for key in ("fiveSecondBlankCards", "hiddenOrganicCards", "stuckImages")
}
print("IMAGE_VISIBILITY_SUMMARY: " + json.dumps(summary, sort_keys=True))
if any(failures.values()):
    raise SystemExit("FAIL: " + json.dumps(failures, sort_keys=True))
print(f"PASS: {len(samples)} down/up samples contain no five-second blank, stuck, or wrongly hidden images")
