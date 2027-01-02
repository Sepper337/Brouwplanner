#!/usr/bin/env python3
import hashlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROJECT = ROOT / "Brouwplanner.xcodeproj"


def oid(seed):
    return hashlib.md5(seed.encode()).hexdigest()[:24].upper()


def quote(value):
    return '"' + value.replace('\\', '\\\\').replace('"', '\\"') + '"'


def file_type(path):
    suffix = path.suffix
    return {
        ".swift": "sourcecode.swift",
        ".json": "text.json",
        ".py": "text.script.python",
        ".md": "net.daringfireball.markdown",
        ".xcassets": "folder.assetcatalog",
        ".entitlements": "text.plist.entitlements",
        ".plist": "text.plist.xml",
    }[suffix]


def main():
    app_files = sorted((ROOT / "Brouwplanner").rglob("*.swift"))
    test_files = sorted((ROOT / "BrouwplannerTests").rglob("*.swift"))
    widget_files = sorted((ROOT / "BrouwplannerWidgets").rglob("*.swift"))
    widget_source_files = widget_files + [
        ROOT / "Brouwplanner/Storage/WidgetSnapshotStore.swift",
        ROOT / "Brouwplanner/Storage/SecureJSONFile.swift",
    ]
    entitlements_file = ROOT / "Brouwplanner/Brouwplanner.entitlements"
    widget_info_plist = ROOT / "BrouwplannerWidgets/Info.plist"
    tool_files = sorted((ROOT / "Tools").glob("*.py"))
    resource_files = [ROOT / "Brouwplanner/Resources/workbook.json", ROOT / "Brouwplanner/Assets.xcassets"]
    app_target = oid("target-app")
    test_target = oid("target-tests")
    project_id = oid("project")
    app_product = oid("product-app")
    test_product = oid("product-tests")
    widget_target = oid("target-widgets")
    widget_product = oid("product-widgets")
    widget_proxy = oid("proxy-widgets")
    widget_dependency = oid("dependency-widgets")
    widget_product_embed = oid("build-widget-product-embed")
    main_group = oid("group-main")
    products_group = oid("group-products")
    app_group = oid("group-app")
    tests_group = oid("group-tests")
    widgets_group = oid("group-widgets")
    tools_group = oid("group-tools")
    subgroup_ids = {name: oid("group-" + name) for name in ["Models", "Engine", "Resources", "Views", "Storage"]}
    file_ids = {path: oid("file-" + str(path.relative_to(ROOT))) for path in app_files + test_files + tool_files + resource_files + widget_source_files + [entitlements_file, widget_info_plist, ROOT / "README.md"]}
    build_ids = {path: oid("build-" + str(path.relative_to(ROOT))) for path in app_files + test_files + resource_files}
    widget_build_ids = {path: oid("widget-build-" + str(path.relative_to(ROOT))) for path in widget_source_files}
    app_product_build = oid("build-app-product-in-tests")
    proxy_id = oid("proxy-test-app")
    dependency_id = oid("dependency-test-app")
    phase_ids = {name: oid("phase-" + name) for name in ["app-sources", "app-frameworks", "app-resources", "app-embed-widgets", "test-sources", "test-frameworks", "test-resources", "widget-sources", "widget-frameworks", "widget-resources"]}
    configuration_ids = {}
    for target in ["project", "app", "tests", "widgets"]:
        for configuration in ["Debug", "Release"]:
            configuration_ids[(target, configuration)] = oid(f"configuration-{target}-{configuration}")
    list_ids = {target: oid("configuration-list-" + target) for target in ["project", "app", "tests", "widgets"]}

    lines = ["// !$*UTF8*$!", "{"]
    lines += ["\tarchiveVersion = 1;", "\tclasses = {", "\t};", "\tobjectVersion = 56;", "\tobjects = {"]

    lines.append("\n/* Begin PBXBuildFile section */")
    for path in app_files + resource_files + test_files:
        lines.append(f"\t\t{build_ids[path]} = {{isa = PBXBuildFile; fileRef = {file_ids[path]}; }};")
    for path in widget_source_files:
        lines.append(f"\t\t{widget_build_ids[path]} = {{isa = PBXBuildFile; fileRef = {file_ids[path]}; }};")
    lines.append(f"\t\t{widget_product_embed} = {{isa = PBXBuildFile; fileRef = {widget_product}; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }}; }};")
    lines.append(f"\t\t{app_product_build} = {{isa = PBXBuildFile; fileRef = {app_product}; }};")
    lines.append("/* End PBXBuildFile section */")

    lines.append("\n/* Begin PBXContainerItemProxy section */")
    lines.append(f"\t\t{proxy_id} = {{isa = PBXContainerItemProxy; containerPortal = {project_id}; proxyType = 1; remoteGlobalIDString = {app_target}; remoteInfo = Brouwplanner; }};")
    lines.append(f"\t\t{widget_proxy} = {{isa = PBXContainerItemProxy; containerPortal = {project_id}; proxyType = 1; remoteGlobalIDString = {widget_target}; remoteInfo = BrouwplannerWidgets; }};")
    lines.append("/* End PBXContainerItemProxy section */")

    lines.append("\n/* Begin PBXFileReference section */")
    for path, identifier in file_ids.items():
        lines.append(f"\t\t{identifier} = {{isa = PBXFileReference; lastKnownFileType = {file_type(path)}; path = {quote(path.name)}; sourceTree = \"<group>\"; }};")
    lines.append(f"\t\t{app_product} = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = Brouwplanner.app; sourceTree = BUILT_PRODUCTS_DIR; }};")
    lines.append(f"\t\t{test_product} = {{isa = PBXFileReference; explicitFileType = wrapper.cocoa-touch-unit-test; includeInIndex = 0; path = BrouwplannerTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};")
    lines.append(f"\t\t{widget_product} = {{isa = PBXFileReference; explicitFileType = wrapper.app-extension; includeInIndex = 0; path = BrouwplannerWidgets.appex; sourceTree = BUILT_PRODUCTS_DIR; }};")
    lines.append("/* End PBXFileReference section */")

    lines.append("\n/* Begin PBXFrameworksBuildPhase section */")
    for name in ["app-frameworks", "test-frameworks", "widget-frameworks"]:
        lines.append(f"\t\t{phase_ids[name]} = {{isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (")
        if name == "test-frameworks":
            lines.append(f"\t\t\t{app_product_build},")
        lines.append("\t\t); runOnlyForDeploymentPostprocessing = 0; };")
    lines.append("/* End PBXFrameworksBuildPhase section */")

    lines.append("\n/* Begin PBXGroup section */")
    lines.append(f"\t\t{main_group} = {{isa = PBXGroup; children = (")
    for identifier in [app_group, tests_group, widgets_group, tools_group, oid("file-README.md"), products_group]:
        lines.append(f"\t\t\t{identifier},")
    lines.append("\t\t); sourceTree = \"<group>\"; };")
    lines.append(f"\t\t{products_group} = {{isa = PBXGroup; children = (")
    for identifier in [app_product, test_product, widget_product]:
        lines.append(f"\t\t\t{identifier},")
    lines.append("\t\t); name = Products; sourceTree = \"<group>\"; };")
    lines.append(f"\t\t{app_group} = {{isa = PBXGroup; path = Brouwplanner; sourceTree = \"<group>\"; children = (")
    root_app_files = [path for path in app_files if path.parent == ROOT / "Brouwplanner"]
    for path in root_app_files:
        lines.append(f"\t\t\t{file_ids[path]},")
    lines.append(f"\t\t\t{file_ids[ROOT / 'Brouwplanner/Assets.xcassets']},")
    lines.append(f"\t\t\t{file_ids[entitlements_file]},")
    for name in ["Models", "Engine", "Resources", "Views", "Storage"]:
        lines.append(f"\t\t\t{subgroup_ids[name]},")
    lines.append("\t\t); };")
    for name, identifier in subgroup_ids.items():
        lines.append(f"\t\t{identifier} = {{isa = PBXGroup; path = {name}; sourceTree = \"<group>\"; children = (")
        for path in sorted((ROOT / "Brouwplanner" / name).iterdir()):
            if path in file_ids:
                lines.append(f"\t\t\t{file_ids[path]},")
        lines.append("\t\t); };")
    lines.append(f"\t\t{tests_group} = {{isa = PBXGroup; path = BrouwplannerTests; sourceTree = \"<group>\"; children = (")
    for path in test_files:
        lines.append(f"\t\t\t{file_ids[path]},")
    lines.append("\t\t); };")
    lines.append(f"\t\t{widgets_group} = {{isa = PBXGroup; path = BrouwplannerWidgets; sourceTree = \"<group>\"; children = (")
    for path in widget_files:
        lines.append(f"\t\t\t{file_ids[path]},")
    lines.append(f"\t\t\t{file_ids[widget_info_plist]},")
    lines.append("\t\t); };")
    lines.append(f"\t\t{tools_group} = {{isa = PBXGroup; path = Tools; sourceTree = \"<group>\"; children = (")
    for path in tool_files:
        lines.append(f"\t\t\t{file_ids[path]},")
    lines.append("\t\t); };")
    lines.append("/* End PBXGroup section */")

    lines.append("\n/* Begin PBXNativeTarget section */")
    for target, name, product, product_type, phases in [
        (app_target, "Brouwplanner", app_product, "com.apple.product-type.application", ["app-sources", "app-frameworks", "app-resources", "app-embed-widgets"]),
        (test_target, "BrouwplannerTests", test_product, "com.apple.product-type.bundle.unit-test", ["test-sources", "test-frameworks", "test-resources"]),
    ]:
        lines.append(f"\t\t{target} = {{isa = PBXNativeTarget; buildConfigurationList = {list_ids['app' if target == app_target else 'tests']}; buildPhases = (")
        for phase in phases:
            lines.append(f"\t\t\t{phase_ids[phase]},")
        lines.append("\t\t); buildRules = (); dependencies = (")
        if target == app_target:
            lines.append(f"\t\t\t{widget_dependency},")
        if target == test_target:
            lines.append(f"\t\t\t{dependency_id},")
        lines.append(f"\t\t); name = {name}; productName = {name}; productReference = {product}; productType = \"{product_type}\"; }};")
    lines.append(f"\t\t{widget_target} = {{isa = PBXNativeTarget; buildConfigurationList = {list_ids['widgets']}; buildPhases = (")
    for phase in ["widget-sources", "widget-frameworks", "widget-resources"]:
        lines.append(f"\t\t\t{phase_ids[phase]},")
    lines.append(f"\t\t); buildRules = (); dependencies = (); name = BrouwplannerWidgets; productName = BrouwplannerWidgets; productReference = {widget_product}; productType = \"com.apple.product-type.app-extension\"; }};")
    lines.append("/* End PBXNativeTarget section */")

    lines.append("\n/* Begin PBXProject section */")
    lines.append(f"\t\t{project_id} = {{isa = PBXProject; attributes = {{ BuildIndependentTargetsInParallel = YES; LastSwiftUpdateCheck = 1600; LastUpgradeCheck = 1600; TargetAttributes = {{ {test_target} = {{ TestTargetID = {app_target}; }}; }}; }}; buildConfigurationList = {list_ids['project']}; compatibilityVersion = \"Xcode 14.0\"; developmentRegion = nl; hasScannedForEncodings = 0; knownRegions = (nl, Base, en, ); mainGroup = {main_group}; productRefGroup = {products_group}; projectDirPath = \"\"; projectRoot = \"\"; targets = ({app_target}, {widget_target}, {test_target}, ); }};")
    lines.append("/* End PBXProject section */")

    lines.append("\n/* Begin PBXResourcesBuildPhase section */")
    for name in ["app-resources", "test-resources", "widget-resources"]:
        lines.append(f"\t\t{phase_ids[name]} = {{isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = (")
        if name == "app-resources":
            for path in resource_files:
                lines.append(f"\t\t\t{build_ids[path]},")
        lines.append("\t\t); runOnlyForDeploymentPostprocessing = 0; };")
    lines.append("/* End PBXResourcesBuildPhase section */")

    lines.append("\n/* Begin PBXCopyFilesBuildPhase section */")
    lines.append(f"\t\t{phase_ids['app-embed-widgets']} = {{isa = PBXCopyFilesBuildPhase; buildActionMask = 2147483647; dstPath = \"\"; dstSubfolderSpec = 13; files = (")
    lines.append(f"\t\t\t{widget_product_embed},")
    lines.append("\t\t); name = \"Embed Foundation Extensions\"; runOnlyForDeploymentPostprocessing = 0; };")
    lines.append("/* End PBXCopyFilesBuildPhase section */")

    lines.append("\n/* Begin PBXSourcesBuildPhase section */")
    for name, files in [("app-sources", app_files), ("test-sources", test_files), ("widget-sources", widget_source_files)]:
        lines.append(f"\t\t{phase_ids[name]} = {{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = (")
        for path in files:
            identifier = widget_build_ids[path] if name == "widget-sources" else build_ids[path]
            lines.append(f"\t\t\t{identifier},")
        lines.append("\t\t); runOnlyForDeploymentPostprocessing = 0; };")
    lines.append("/* End PBXSourcesBuildPhase section */")

    lines.append("\n/* Begin PBXTargetDependency section */")
    lines.append(f"\t\t{dependency_id} = {{isa = PBXTargetDependency; target = {app_target}; targetProxy = {proxy_id}; }};")
    lines.append(f"\t\t{widget_dependency} = {{isa = PBXTargetDependency; target = {widget_target}; targetProxy = {widget_proxy}; }};")
    lines.append("/* End PBXTargetDependency section */")

    lines.append("\n/* Begin XCBuildConfiguration section */")
    for (target, configuration), identifier in configuration_ids.items():
        lines.append(f"\t\t{identifier} = {{isa = XCBuildConfiguration; buildSettings = {{")
        if target == "project":
            settings = {
                "ALWAYS_SEARCH_USER_PATHS": "NO",
                "CLANG_ENABLE_MODULES": "YES",
                "IPHONEOS_DEPLOYMENT_TARGET": "17.0",
                "SDKROOT": "iphoneos",
                "SWIFT_STRICT_CONCURRENCY": "minimal",
                "SWIFT_VERSION": "5.0",
            }
            if configuration == "Debug":
                settings.update({"DEBUG_INFORMATION_FORMAT": "dwarf", "ONLY_ACTIVE_ARCH": "YES"})
            else:
                settings["DEBUG_INFORMATION_FORMAT"] = "dwarf-with-dsym"
        elif target == "app":
            settings = {
                "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
                "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "AccentColor",
                "CODE_SIGN_STYLE": "Automatic",
                "CODE_SIGN_ENTITLEMENTS": "Brouwplanner/Brouwplanner.entitlements",
                "INFOPLIST_KEY_CFBundleURLTypes": "({ CFBundleURLSchemes = (brouwplanner); })",
                "CURRENT_PROJECT_VERSION": "1",
                "GENERATE_INFOPLIST_FILE": "YES",
                "INFOPLIST_KEY_UIApplicationSceneManifest_Generation": "YES",
                "INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents": "YES",
                "INFOPLIST_KEY_UILaunchScreen_Generation": "YES",
                "INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone": "UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight",
                "INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad": "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight",
                "INFOPLIST_KEY_UIRequiresFullScreen": "NO",
                "LD_RUNPATH_SEARCH_PATHS": "$(inherited) @executable_path/Frameworks",
                "MARKETING_VERSION": "1.0",
                "PRODUCT_BUNDLE_IDENTIFIER": "nl.sepper337.brouwplanner",
                "PRODUCT_NAME": "$(TARGET_NAME)",
                "SWIFT_EMIT_LOC_STRINGS": "YES",
                "TARGETED_DEVICE_FAMILY": "1,2",
            }
            if configuration == "Debug":
                settings.update({"ENABLE_TESTABILITY": "YES", "MTL_ENABLE_DEBUG_INFO": "INCLUDE_SOURCE", "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG", "SWIFT_OPTIMIZATION_LEVEL": "-Onone"})
            else:
                settings.update({"SWIFT_COMPILATION_MODE": "wholemodule", "SWIFT_OPTIMIZATION_LEVEL": "-O", "VALIDATE_PRODUCT": "YES"})
        elif target == "widgets":
            settings = {
                "CODE_SIGN_STYLE": "Automatic",
                "CODE_SIGN_ENTITLEMENTS": "Brouwplanner/Brouwplanner.entitlements",
                "CURRENT_PROJECT_VERSION": "1",
                "GENERATE_INFOPLIST_FILE": "YES",
                "INFOPLIST_FILE": "BrouwplannerWidgets/Info.plist",
                "LD_RUNPATH_SEARCH_PATHS": "$(inherited) @executable_path/Frameworks @loader_path/Frameworks",
                "PRODUCT_BUNDLE_IDENTIFIER": "nl.sepper337.brouwplanner.widgets",
                "PRODUCT_NAME": "$(TARGET_NAME)",
                "SKIP_INSTALL": "YES",
                "SWIFT_EMIT_LOC_STRINGS": "YES",
                "TARGETED_DEVICE_FAMILY": "1,2",
            }
            if configuration == "Debug":
                settings.update({"MTL_ENABLE_DEBUG_INFO": "INCLUDE_SOURCE", "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG", "SWIFT_OPTIMIZATION_LEVEL": "-Onone"})
            else:
                settings.update({"SWIFT_COMPILATION_MODE": "wholemodule", "SWIFT_OPTIMIZATION_LEVEL": "-O", "VALIDATE_PRODUCT": "YES"})
        else:
            settings = {
                "BUNDLE_LOADER": "$(TEST_HOST)",
                "CODE_SIGN_STYLE": "Automatic",
                "GENERATE_INFOPLIST_FILE": "YES",
                "IPHONEOS_DEPLOYMENT_TARGET": "17.0",
                "LD_RUNPATH_SEARCH_PATHS": "$(inherited) @executable_path/Frameworks @loader_path/Frameworks",
                "PRODUCT_BUNDLE_IDENTIFIER": "nl.sepper337.brouwplannerTests",
                "PRODUCT_NAME": "$(TARGET_NAME)",
                "SWIFT_EMIT_LOC_STRINGS": "NO",
                "SWIFT_VERSION": "5.0",
                "TEST_HOST": "$(BUILT_PRODUCTS_DIR)/Brouwplanner.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/Brouwplanner",
            }
        for key, value in settings.items():
            rendered = quote(value) if any(character in value for character in " $/,") or key == "INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone" else value
            lines.append(f"\t\t\t{key} = {rendered};")
        lines.append("\t\t}; " + f"name = {configuration}; }};")
    lines.append("/* End XCBuildConfiguration section */")

    lines.append("\n/* Begin XCConfigurationList section */")
    for target in ["project", "app", "tests", "widgets"]:
        lines.append(f"\t\t{list_ids[target]} = {{isa = XCConfigurationList; buildConfigurations = (")
        for configuration in ["Debug", "Release"]:
            lines.append(f"\t\t\t{configuration_ids[(target, configuration)]},")
        lines.append("\t\t); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; };")
    lines.append("/* End XCConfigurationList section */")

    lines += ["\t};", f"\trootObject = {project_id};", "}"]
    PROJECT.mkdir(exist_ok=True)
    (PROJECT / "project.pbxproj").write_text("\n".join(lines) + "\n")

    scheme_dir = PROJECT / "xcshareddata/xcschemes"
    scheme_dir.mkdir(parents=True, exist_ok=True)
    app_reference = f"BuildableIdentifier = \"primary\" BlueprintIdentifier = \"{app_target}\" BuildableName = \"Brouwplanner.app\" BlueprintName = \"Brouwplanner\" ReferencedContainer = \"container:Brouwplanner.xcodeproj\""
    test_reference = f"BuildableIdentifier = \"primary\" BlueprintIdentifier = \"{test_target}\" BuildableName = \"BrouwplannerTests.xctest\" BlueprintName = \"BrouwplannerTests\" ReferencedContainer = \"container:Brouwplanner.xcodeproj\""
    widget_reference = f"BuildableIdentifier = \"primary\" BlueprintIdentifier = \"{widget_target}\" BuildableName = \"BrouwplannerWidgets.appex\" BlueprintName = \"BrouwplannerWidgets\" ReferencedContainer = \"container:Brouwplanner.xcodeproj\""
    scheme = f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1600" version="1.7">
   <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES">
      <BuildActionEntries>
         <BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">
            <BuildableReference {app_reference}/>
         </BuildActionEntry>
         <BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">
            <BuildableReference {widget_reference}/>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES">
      <Testables>
         <TestableReference skipped="NO">
            <BuildableReference {test_reference}/>
         </TestableReference>
      </Testables>
   </TestAction>
   <LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES">
      <BuildableProductRunnable runnableDebuggingMode="0">
         <BuildableReference {app_reference}/>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" savedToolIdentifier="" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES">
      <BuildableProductRunnable runnableDebuggingMode="0">
         <BuildableReference {app_reference}/>
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction buildConfiguration="Debug"/>
   <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>
'''
    (scheme_dir / "Brouwplanner.xcscheme").write_text(scheme)
    print(f"Gegenereerd: {PROJECT / 'project.pbxproj'}")
    print(f"App-bronnen: {len(app_files)}, tests: {len(test_files)}, widget-bronnen: {len(widget_files)}, widgettarget-bronnen: {len(widget_source_files)}, resources: {len(resource_files)}")


if __name__ == "__main__":
    main()
