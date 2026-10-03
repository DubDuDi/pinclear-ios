#!/usr/bin/env python3
"""CLI-only simulator launch regression: verify survival and capture the screen."""
import argparse, json, re, subprocess, time
from pathlib import Path
parser=argparse.ArgumentParser()
parser.add_argument('device')
parser.add_argument('app',type=Path)
parser.add_argument('--duration',type=float,default=12)
parser.add_argument('--screenshot',type=Path)
parser.add_argument('--startup-metrics',action='store_true')
args=parser.parse_args()
def command(*parts):
    return subprocess.run(parts,text=True,capture_output=True,check=True).stdout
command('xcrun','simctl','install',args.device,str(args.app))
metrics=None
if args.startup_metrics:
    container=Path(command('xcrun','simctl','get_app_container',args.device,'com.kleja.PinterestClean','data').strip())
    metrics=container/'Library/Application Support/PinterestClean/launch-metrics.json'
    metrics.unlink(missing_ok=True)
output=command('xcrun','simctl','launch','--terminate-running-process',args.device,'com.kleja.PinterestClean',*(['-PinterestLaunchMetrics'] if args.startup_metrics else []))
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
if args.startup_metrics:
    if not metrics or not metrics.exists(): raise SystemExit('FAIL: Debug app did not emit startup metrics')
    values=json.loads(metrics.read_text())
    if 'webRequestSeconds' not in values or 'nativeVisibleSeconds' not in values:
        raise SystemExit('FAIL: initial WebView request or native visibility not recorded')
    if 'filtersPreparedSeconds' in values and values['webRequestSeconds'] >= values['filtersPreparedSeconds']:
        raise SystemExit('FAIL: first page request waited for filter preparation')
    if 'firstFinishSeconds' in values:
        if 'firstPresentationReadySeconds' not in values:
            raise SystemExit('FAIL: finished page never reported a filtered, settled presentation')
        if values['firstPresentationReadySeconds'] < values['firstFinishSeconds']:
            raise SystemExit('FAIL: content was revealed before page completion')
    print('STARTUP_METRICS: '+json.dumps(values,sort_keys=True))
