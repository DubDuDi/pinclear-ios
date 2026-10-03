#!/usr/bin/env python3
"""Build/run a separate iOS callback fixture via simctl; no account or UI automation."""
from pathlib import Path
import argparse, plistlib, shutil, subprocess, threading
from http.server import BaseHTTPRequestHandler, HTTPServer
parser=argparse.ArgumentParser()
parser.add_argument('device',help='Booted simulator UDID')
args=parser.parse_args()
root=Path(__file__).resolve().parent.parent
fixture=root/'build/AuthFixtureProject'
for folder in ['scripts','PinterestClean/Core','PinterestClean/Web','PinterestClean/Resources']:
    (fixture/folder).mkdir(parents=True,exist_ok=True)
for src,dest in [('Tests/AuthSimulatorHarness.swift','PinterestClean/AuthSimulatorHarness.swift'),('PinterestClean/Core/NavigationPolicy.swift','PinterestClean/Core/NavigationPolicy.swift'),('PinterestClean/Web/AuthResume.swift','PinterestClean/Web/AuthResume.swift'),('PinterestClean/Core/AuthReturnTracker.swift','PinterestClean/Core/AuthReturnTracker.swift'),('PinterestClean/Core/ChromePalette.swift','PinterestClean/Core/ChromePalette.swift'),('PinterestClean/Core/DocumentReadinessGate.swift','PinterestClean/Core/DocumentReadinessGate.swift'),('PinterestClean/Web/PinterestWebView.swift','PinterestClean/Web/PinterestWebView.swift'),('PinterestClean/Web/PageChromeController.swift','PinterestClean/Web/PageChromeController.swift'),('PinterestClean/Web/ThreeFingerSettingsAccess.swift','PinterestClean/Web/ThreeFingerSettingsAccess.swift'),('PinterestClean/Resources/native.js','PinterestClean/Resources/native.js'),('PinterestClean/Resources/seed-filters.json','PinterestClean/Resources/seed-filters.json'),('PinterestClean/Resources/launch_screen_animation.json','PinterestClean/Resources/launch_screen_animation.json'),('PinterestClean/Resources/LaunchScreen.storyboard','PinterestClean/Resources/LaunchScreen.storyboard')]:
    shutil.copyfile(root/src,fixture/dest)
shutil.copytree(root/'PinterestClean/Resources/Assets.xcassets',fixture/'PinterestClean/Resources/Assets.xcassets',dirs_exist_ok=True)
class RedirectHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == '/provider':
            self.send_response(302)
            self.send_header('Location','/complete')
            self.send_header('Content-Length','0')
            self.end_headers()
        else:
            body=b'<html><body>Fixture completed</body></html>'
            self.send_response(200)
            self.send_header('Content-Type','text/html')
            self.send_header('Content-Length',str(len(body)))
            self.end_headers(); self.wfile.write(body)
    def log_message(self,*args): pass
server=HTTPServer(('127.0.0.1',0),RedirectHandler)
threading.Thread(target=server.serve_forever,daemon=True).start()
base_url=f'http://127.0.0.1:{server.server_port}'
info_redirect={'baseURL':base_url}
(fixture/'PinterestClean/Resources/redirect-fixture.plist').write_bytes(plistlib.dumps(info_redirect))
generator=(root/'scripts/generate-project.py').read_text().replace("'com.kleja.PinterestClean'","'com.kleja.PinterestAuthFixtures'")
generator=generator.replace("root / 'PinterestClean/Resources/native.js',", "root / 'PinterestClean/Resources/native.js', root / 'PinterestClean/Resources/redirect-fixture.plist',")
generator=generator.replace("'json': 'text.json',", "'json': 'text.json', 'plist': 'text.plist.xml',")
(fixture/'scripts/generate-project.py').write_text(generator)
info=plistlib.loads((root/'PinterestClean/Info.plist').read_bytes())
info['CFBundleDisplayName']='Auth fixtures'
# Test-only permission for the credential-free loopback HTTP redirect.
info['NSAppTransportSecurity']={'NSAllowsArbitraryLoadsInWebContent':True}
scene=info['UIApplicationSceneManifest']['UISceneConfigurations']['UIWindowSceneSessionRoleApplication'][0]
scene['UISceneConfigurationName']='AuthFixture'
scene['UISceneDelegateClassName']='$(PRODUCT_MODULE_NAME).AuthFixtureSceneDelegate'
(fixture/'PinterestClean/Info.plist').write_bytes(plistlib.dumps(info))
subprocess.run(['python3',str(fixture/'scripts/generate-project.py')],check=True)
log=root/'build/auth-fixture-build.log'
with log.open('w') as output:
    result=subprocess.run(['xcodebuild','-project',str(fixture/'PinterestClean.xcodeproj'),'-scheme','PinterestClean','-configuration','Debug','-sdk','iphonesimulator','-derivedDataPath',str(fixture/'DerivedData'),'CODE_SIGNING_ALLOWED=NO','build'],stdout=output,stderr=subprocess.STDOUT)
if result.returncode:
    for line in log.read_text().splitlines():
        if 'error:' in line: print(line)
    raise SystemExit(result.returncode)
app=fixture/'DerivedData/Build/Products/Debug-iphonesimulator/PinterestClean.app'
subprocess.run(['xcrun','simctl','install',args.device,str(app)],check=True)
result=subprocess.run(['xcrun','simctl','launch','--terminate-running-process','--console',args.device,'com.kleja.PinterestAuthFixtures'],capture_output=True,text=True,timeout=45)
server.shutdown(); server.server_close()
print(result.stdout)
if result.returncode or 'AUTH_SIM_RESULT: 33/33 checks passed' not in result.stdout:
    print(result.stderr[-2500:])
    raise SystemExit('Simulator auth fixture failed')
