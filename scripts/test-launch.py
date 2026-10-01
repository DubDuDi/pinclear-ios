#!/usr/bin/env python3
"""CLI-only simulator launch regression: verify survival and capture the screen."""
import argparse, re, subprocess, time
from pathlib import Path
parser=argparse.ArgumentParser()
parser.add_argument('device')
parser.add_argument('app',type=Path)
parser.add_argument('--duration',type=float,default=12)
parser.add_argument('--screenshot',type=Path)
args=parser.parse_args()
def command(*parts):
    return subprocess.run(parts,text=True,capture_output=True,check=True).stdout
command('xcrun','simctl','install',args.device,str(args.app))
output=command('xcrun','simctl','launch','--terminate-running-process',args.device,'com.kleja.PinterestClean')
match=re.search(r'com\.kleja\.PinterestClean:\s*(\d+)',output)
if not match: raise SystemExit('FAIL: launch did not return an app PID')
pid=int(match[1]); deadline=time.monotonic()+args.duration
while time.monotonic()<deadline:
    probe=subprocess.run(['ps','-p',str(pid),'-o','stat=,comm='],text=True,capture_output=True)
    if probe.returncode or not probe.stdout.strip() or probe.stdout.lstrip().startswith('Z'):
        print(f'FAIL: app exited during launch observation (PID {pid})')
        raise SystemExit(1)
    time.sleep(0.25)
if args.screenshot:
    args.screenshot.parent.mkdir(parents=True,exist_ok=True)
    command('xcrun','simctl','io',args.device,'screenshot',str(args.screenshot))
print(f'PASS: app PID {pid} remained alive for {args.duration:g}s after launch')
