#!/usr/bin/env python3
import hashlib, json
from pathlib import Path
root = Path(__file__).resolve().parent.parent
project = root / 'PinterestClean.xcodeproj'
project.mkdir(exist_ok=True)
objects = {}
def ident(key): return hashlib.sha1(key.encode()).hexdigest()[:24].upper()
def add(key, value): objects[ident(key)] = value; return ident(key)
def quote(value): return json.dumps(str(value))
sources = sorted((root / 'PinterestClean').rglob('*.swift'))
resources = [root / 'PinterestClean/Resources/native.js', root / 'PinterestClean/Resources/seed-filters.json', root / 'PinterestClean/Resources/launch_screen_animation.json', root / 'PinterestClean/Resources/Assets.xcassets', root / 'PinterestClean/Resources/LaunchScreen.storyboard']
source_build, resource_build, refs = [], [], []
for path in sources + resources:
    rel = str(path.relative_to(root)); suffix = path.suffix
    typ = {'swift': 'sourcecode.swift', 'js': 'sourcecode.javascript', 'json': 'text.json', 'xcassets': 'folder.assetcatalog', 'storyboard': 'file.storyboard'}[suffix[1:]]
    ref = add(rel, '{isa = PBXFileReference; lastKnownFileType = '+typ+'; path = '+quote(rel)+'; sourceTree = SOURCE_ROOT;}')
    refs.append(ref)
    build = add('build-'+rel, '{isa = PBXBuildFile; fileRef = '+ref+';}')
    (source_build if path in sources else resource_build).append(build)
product = add('product', '{isa = PBXFileReference; explicitFileType = wrapper.application; path = PinterestClean.app; sourceTree = BUILT_PRODUCTS_DIR;}')
products = add('products', '{isa = PBXGroup; children = ('+product+'); name = Products; sourceTree = "<group>";}')
group = add('group', '{isa = PBXGroup; children = ('+','.join(refs+[products])+'); sourceTree = "<group>";}')
source_phase = add('sources', '{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ('+','.join(source_build)+'); runOnlyForDeploymentPostprocessing = 0;}')
resource_phase = add('resources', '{isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = ('+','.join(resource_build)+'); runOnlyForDeploymentPostprocessing = 0;}')
framework_phase = add('frameworks', '{isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;}')
def configurations(key, target):
    configs=[]
    for name in ['Debug','Release']:
        settings = {'IPHONEOS_DEPLOYMENT_TARGET':'17.0','SDKROOT':'iphoneos','SWIFT_VERSION':'5.0','CLANG_ENABLE_MODULES':'YES','CLANG_ENABLE_OBJC_ARC':'YES'}
        if target:
            settings.update({'PRODUCT_BUNDLE_IDENTIFIER':'com.kleja.PinterestClean','PRODUCT_NAME':'$(TARGET_NAME)','INFOPLIST_FILE':'PinterestClean/Info.plist','GENERATE_INFOPLIST_FILE':'NO','TARGETED_DEVICE_FAMILY':'1','CODE_SIGN_STYLE':'Automatic','MARKETING_VERSION':'1.0.4','CURRENT_PROJECT_VERSION':'12','ASSETCATALOG_COMPILER_APPICON_NAME':'AppIcon','LD_RUNPATH_SEARCH_PATHS':'$(inherited) @executable_path/Frameworks','SUPPORTED_PLATFORMS':'iphoneos iphonesimulator','SUPPORTS_MACCATALYST':'NO','SWIFT_EMIT_LOC_STRINGS':'YES'})
        settings.update({'SWIFT_OPTIMIZATION_LEVEL':'-Onone' if name=='Debug' else '-O','DEBUG_INFORMATION_FORMAT':'dwarf' if name=='Debug' else 'dwarf-with-dsym','SWIFT_ACTIVE_COMPILATION_CONDITIONS':'DEBUG' if name=='Debug' else ''})
        configs.append(add(key+name,'{isa = XCBuildConfiguration; buildSettings = {'+' '.join(k+' = '+quote(v)+';' for k,v in settings.items())+'}; name = '+name+';}'))
    return add(key+'list','{isa = XCConfigurationList; buildConfigurations = ('+','.join(configs)+'); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release;}')
target_configs = configurations('target',True)
project_configs = configurations('project',False)
target = add('target','{isa = PBXNativeTarget; buildConfigurationList = '+target_configs+'; buildPhases = ('+','.join([source_phase,framework_phase,resource_phase])+'); buildRules = (); dependencies = (); name = PinterestClean; productName = PinterestClean; productReference = '+product+'; productType = "com.apple.product-type.application";}')
proj = add('project','{isa = PBXProject; attributes = {LastUpgradeCheck = 2700;}; buildConfigurationList = '+project_configs+'; compatibilityVersion = "Xcode 14.0"; developmentRegion = en; hasScannedForEncodings = 0; knownRegions = (en,Base); mainGroup = '+group+'; productRefGroup = '+products+'; projectDirPath = ""; projectRoot = ""; targets = ('+target+');}')
(project/'project.pbxproj').write_text('// !$*UTF8*$!\n{archiveVersion = 1; classes = {}; objectVersion = 56; objects = {\n'+'\n'.join(k+' = '+v+';' for k,v in objects.items())+'\n}; rootObject = '+proj+';}\n')
scheme_dir = project/'xcshareddata/xcschemes'; scheme_dir.mkdir(parents=True,exist_ok=True)
ref = f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{target}" BuildableName="PinterestClean.app" BlueprintName="PinterestClean" ReferencedContainer="container:PinterestClean.xcodeproj"/>'
(scheme_dir/'PinterestClean.xcscheme').write_text(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="2700" version="1.3"><BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries><BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">{ref}</BuildActionEntry></BuildActionEntries></BuildAction><TestAction buildConfiguration="Debug"/><LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES"><BuildableProductRunnable runnableDebuggingMode="0">{ref}</BuildableProductRunnable></LaunchAction><ProfileAction buildConfiguration="Release"><BuildableProductRunnable runnableDebuggingMode="0">{ref}</BuildableProductRunnable></ProfileAction><AnalyzeAction buildConfiguration="Debug"/><ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/></Scheme>''')
