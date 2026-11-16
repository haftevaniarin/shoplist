#!/usr/bin/env python3
"""Generate the checked-in Xcode project using only Python's standard library."""
from pathlib import Path
import hashlib

ROOT = Path(__file__).resolve().parent.parent
project = ROOT / "ShopList.xcodeproj"
project.mkdir(exist_ok=True)
objects = {}

def uid(key):
    return hashlib.sha1(key.encode()).hexdigest()[:24].upper()

def add(key, value):
    identifier = uid(key)
    objects[identifier] = value
    return identifier

def array(values):
    return "(" + ", ".join(values) + ")"

def quote(value):
    return '"' + str(value).replace('\\', '\\\\').replace('"', '\\"') + '"'

app_sources = sorted(str(p.relative_to(ROOT)) for p in (ROOT / "ShopList").rglob("*.swift"))
unit_sources = sorted(str(p.relative_to(ROOT)) for p in (ROOT / "ShopListTests").rglob("*.swift"))
ui_sources = sorted(str(p.relative_to(ROOT)) for p in (ROOT / "ShopListUITests").rglob("*.swift"))
resources = ["ShopList/Resources/MockOCR.txt", "ShopList/Resources/Assets.xcassets", "ShopList/Resources/LaunchScreen.storyboard", "ShopList/Resources/PrivacyInfo.xcprivacy"]
all_paths = app_sources + unit_sources + ui_sources + resources + ["ShopList/Info.plist", "Config/App.xcconfig", "README.md", "DESIGN.md", "Package.swift"]
refs = {}
for path in all_paths:
    kind = "sourcecode.swift" if path.endswith(".swift") else "folder.assetcatalog" if path.endswith(".xcassets") else "file.storyboard" if path.endswith(".storyboard") else "text.plist.xml" if path.endswith((".plist", ".xcprivacy")) else "text.xcconfig" if path.endswith(".xcconfig") else "text"
    refs[path] = add("file:" + path, f'{{isa = PBXFileReference; lastKnownFileType = {kind}; path = {quote(path)}; sourceTree = SOURCE_ROOT;}}')

groups = []
for directory in ["ShopList/Core", "ShopList/Models", "ShopList/Theme", "ShopList/Views", "ShopList/ViewModels", "ShopList/Services", "ShopList/Resources", "ShopListTests", "ShopListUITests"]:
    children = [refs[path] for path in all_paths if path.startswith(directory + "/")]
    groups.append(add("group:" + directory, f'{{isa = PBXGroup; children = {array(children)}; name = {quote(directory)}; sourceTree = "<group>";}}'))
groups.append(add("group:app", f'{{isa = PBXGroup; children = {array([refs["ShopList/ShopListApp.swift"], refs["ShopList/Info.plist"], refs["Config/App.xcconfig"], refs["README.md"], refs["DESIGN.md"], refs["Package.swift"]])}; name = App; sourceTree = "<group>";}}'))

product_refs = []
target_ids = []
project_id = uid("project")
app_target = uid("target:ShopList")

def config_list(key, settings):
    configs = []
    for name in ["Debug", "Release"]:
        values = dict(settings)
        values["SWIFT_OPTIMIZATION_LEVEL"] = "-Onone" if name == "Debug" else "-O"
        values["DEBUG_INFORMATION_FORMAT"] = "dwarf" if name == "Debug" else "dwarf-with-dsym"
        if name == "Debug":
            values["SWIFT_ACTIVE_COMPILATION_CONDITIONS"] = "DEBUG"
            values["ENABLE_TESTABILITY"] = "YES"
        content = " ".join(k + " = " + quote(v) + ";" for k, v in values.items())
        base = f'baseConfigurationReference = {refs["Config/App.xcconfig"]}; ' if key == "ShopList" else ""
        configs.append(add(f"config:{key}:{name}", f'{{isa = XCBuildConfiguration; {base}buildSettings = {{{content}}}; name = {name};}}'))
    return add("configs:" + key, f'{{isa = XCConfigurationList; buildConfigurations = {array(configs)}; defaultConfigurationIsVisible = 0; defaultConfigurationName = Release;}}')

for name, sources, kind, extension in [
    ("ShopList", app_sources, "application", "app"),
    ("ShopListTests", unit_sources, "bundle.unit-test", "xctest"),
    ("ShopListUITests", ui_sources, "bundle.ui-testing", "xctest")
]:
    source_builds = [add("build:" + name + ":" + path, f'{{isa = PBXBuildFile; fileRef = {refs[path]};}}') for path in sources]
    source_phase = add("sources:" + name, f'{{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = {array(source_builds)}; runOnlyForDeploymentPostprocessing = 0;}}')
    resource_builds = [add("resource:" + path, f'{{isa = PBXBuildFile; fileRef = {refs[path]};}}') for path in resources] if name == "ShopList" else []
    resource_phase = add("resources:" + name, f'{{isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = {array(resource_builds)}; runOnlyForDeploymentPostprocessing = 0;}}')
    framework_phase = add("frameworks:" + name, '{isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;}')
    product = add("product:" + name, f'{{isa = PBXFileReference; explicitFileType = {"wrapper.application" if extension == "app" else "wrapper.cfbundle"}; includeInIndex = 0; path = {name}.{extension}; sourceTree = BUILT_PRODUCTS_DIR;}}')
    product_refs.append(product)
    settings = {
        "PRODUCT_NAME": "$(TARGET_NAME)", "PRODUCT_BUNDLE_IDENTIFIER": "com.example." + name,
        "SDKROOT": "iphoneos", "IPHONEOS_DEPLOYMENT_TARGET": "17.0", "SWIFT_VERSION": "5.0",
        "TARGETED_DEVICE_FAMILY": "1,2", "CODE_SIGN_STYLE": "Automatic", "GENERATE_INFOPLIST_FILE": "YES",
        "LD_RUNPATH_SEARCH_PATHS": "$(inherited) @executable_path/Frameworks @loader_path/Frameworks",
        "SUPPORTED_PLATFORMS": "iphoneos iphonesimulator", "SUPPORTS_MACCATALYST": "NO"
    }
    dependencies = []
    if name == "ShopList":
        del settings["PRODUCT_BUNDLE_IDENTIFIER"]  # Supplied by Config/App.xcconfig.
        settings.update({"GENERATE_INFOPLIST_FILE": "NO", "INFOPLIST_FILE": "ShopList/Info.plist", "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon"})
    else:
        proxy = add("proxy:" + name, f'{{isa = PBXContainerItemProxy; containerPortal = {project_id}; proxyType = 1; remoteGlobalIDString = {app_target}; remoteInfo = ShopList;}}')
        dependencies.append(add("dependency:" + name, f'{{isa = PBXTargetDependency; target = {app_target}; targetProxy = {proxy};}}'))
        if name == "ShopListTests":
            settings.update({"TEST_HOST": "$(BUILT_PRODUCTS_DIR)/ShopList.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/ShopList", "BUNDLE_LOADER": "$(TEST_HOST)"})
        else:
            settings["TEST_TARGET_NAME"] = "ShopList"
    configurations = config_list(name, settings)
    target_ids.append(add("target:" + name, f'{{isa = PBXNativeTarget; buildConfigurationList = {configurations}; buildPhases = {array([source_phase, framework_phase, resource_phase])}; buildRules = (); dependencies = {array(dependencies)}; name = {name}; productName = {name}; productReference = {product}; productType = "com.apple.product-type.{kind}";}}'))

products_group = add("group:products", f'{{isa = PBXGroup; children = {array(product_refs)}; name = Products; sourceTree = "<group>";}}')
main_group = add("group:main", f'{{isa = PBXGroup; children = {array(groups + [products_group])}; sourceTree = "<group>";}}')
project_configs = config_list("project", {"CLANG_ENABLE_MODULES": "YES", "CLANG_ENABLE_OBJC_ARC": "YES", "SWIFT_STRICT_CONCURRENCY": "targeted"})
add("project", f'{{isa = PBXProject; attributes = {{LastUpgradeCheck = 1600; BuildIndependentTargetsInParallel = YES;}}; buildConfigurationList = {project_configs}; compatibilityVersion = "Xcode 14.0"; developmentRegion = en; hasScannedForEncodings = 0; knownRegions = (en, Base); mainGroup = {main_group}; productRefGroup = {products_group}; projectDirPath = ""; projectRoot = ""; targets = {array(target_ids)};}}')
content = "// !$*UTF8*$!\n{\narchiveVersion = 1;\nclasses = {};\nobjectVersion = 56;\nobjects = {\n"
content += "\n".join(identifier + " = " + value + ";" for identifier, value in objects.items())
content += "\n};\nrootObject = " + project_id + ";\n}\n"
(project / "project.pbxproj").write_text(content)
scheme_dir = project / "xcshareddata" / "xcschemes"
scheme_dir.mkdir(parents=True, exist_ok=True)

def reference(name, extension):
    return f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uid("target:" + name)}" BuildableName="{name}.{extension}" BlueprintName="{name}" ReferencedContainer="container:ShopList.xcodeproj"/>'

app_ref = reference("ShopList", "app")
test_refs = "".join('<TestableReference skipped="NO">' + reference(name, "xctest") + '</TestableReference>' for name in ["ShopListTests", "ShopListUITests"])
scheme = f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1600" version="1.3">
<BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries><BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">{app_ref}</BuildActionEntry></BuildActionEntries></BuildAction>
<TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES"><Testables>{test_refs}</Testables></TestAction>
<LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES"><BuildableProductRunnable runnableDebuggingMode="0">{app_ref}</BuildableProductRunnable></LaunchAction>
<ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" savedToolIdentifier="" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES"><BuildableProductRunnable runnableDebuggingMode="0">{app_ref}</BuildableProductRunnable></ProfileAction>
<AnalyzeAction buildConfiguration="Debug"/>
<ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>
'''
(scheme_dir / "ShopList.xcscheme").write_text(scheme)
print("Generated ShopList.xcodeproj")
