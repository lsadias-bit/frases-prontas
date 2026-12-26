#!/usr/bin/env python3
"""Gera FrasesProntas.xcodeproj/project.pbxproj e FrasesProntas.xcscheme de forma
determinística, válida e sincronizada com os arquivos reais em disco."""
from pathlib import Path
import hashlib
import xml.sax.saxutils as sax

ROOT = Path(__file__).resolve().parent.parent
PROJ_DIR = ROOT / "FrasesProntas.xcodeproj"
SCHEME_DIR = PROJ_DIR / "xcshareddata" / "xcschemes"


def uid(key: str) -> str:
    return hashlib.sha1(f"FrasesProntas::{key}".encode("utf-8")).hexdigest()[:24].upper()


def rel_files(folder: str, exts=(".swift",), exclude_names=()) -> list[str]:
    base = ROOT / folder
    result = []
    for p in sorted(base.rglob("*")):
        if p.is_file() and p.suffix in exts and p.name not in exclude_names:
            result.append(p.relative_to(ROOT).as_posix())
    return result


def generate() -> None:
    app_swift = rel_files("App", (".swift",))
    kb_swift = rel_files("KeyboardExtension", (".swift",))
    shared_swift = rel_files("Shared", (".swift",))
    data_swift = rel_files("Data", (".swift",))
    services_app = rel_files("Services", (".swift",))
    services_kb = rel_files("Services", (".swift",), exclude_names=("NotificationService.swift",))

    all_swift = sorted(set(app_swift + kb_swift + shared_swift + data_swift + services_app))
    app_sources = sorted(set(app_swift + shared_swift + data_swift + services_app))
    kb_sources = sorted(set(kb_swift + shared_swift + data_swift + services_kb))

    # IDs principais
    id_project = uid("PBXProject")
    id_main_group = uid("MainGroup")
    id_products_group = uid("ProductsGroup")
    id_config_group = uid("ConfigGroup")
    id_frameworks_group = uid("FrameworksGroup")

    id_app_target = uid("Target::FrasesProntas")
    id_kb_target = uid("Target::FrasesProntasTeclado")

    id_app_product = uid("Product::FrasesProntas.app")
    id_kb_product = uid("Product::FrasesProntasTeclado.appex")

    id_app_sources_phase = uid("Sources::App")
    id_app_frameworks_phase = uid("Frameworks::App")
    id_app_resources_phase = uid("Resources::App")
    id_app_embed_phase = uid("EmbedExtensions::App")

    id_kb_sources_phase = uid("Sources::KB")
    id_kb_frameworks_phase = uid("Frameworks::KB")
    id_kb_resources_phase = uid("Resources::KB")

    id_kb_embed_buildfile = uid("BuildFile::EmbedKB")
    id_assets_fileref = uid("FileRef::App/Assets.xcassets")
    id_assets_buildfile = uid("BuildFile::App/Assets.xcassets")

    id_target_dep = uid("TargetDep::KB")
    id_container_proxy = uid("ContainerProxy::KB")

    id_proj_cfg_list = uid("CfgList::Project")
    id_proj_debug = uid("Cfg::Project::Debug")
    id_proj_release = uid("Cfg::Project::Release")

    id_app_cfg_list = uid("CfgList::App")
    id_app_debug = uid("Cfg::App::Debug")
    id_app_release = uid("Cfg::App::Release")

    id_kb_cfg_list = uid("CfgList::KB")
    id_kb_debug = uid("Cfg::KB::Debug")
    id_kb_release = uid("Cfg::KB::Release")

    config_files = [
        "Config/App-Info.plist",
        "Config/App.entitlements",
        "Config/Keyboard-Info.plist",
        "Config/Keyboard.entitlements",
    ]

    # PBXBuildFile section
    build_files_lines = [
        f"\t\t{id_assets_buildfile} /* Assets.xcassets in Resources */ = {{isa = PBXBuildFile; fileRef = {id_assets_fileref} /* Assets.xcassets */; }};",
        f"\t\t{id_kb_embed_buildfile} /* FrasesProntasTeclado.appex in Embed Foundation Extensions */ = {{isa = PBXBuildFile; fileRef = {id_kb_product} /* FrasesProntasTeclado.appex */; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }}; }};",
    ]
    for path in app_sources:
        name = Path(path).name
        build_files_lines.append(
            f"\t\t{uid('BF::App::' + path)} /* {name} in Sources */ = {{isa = PBXBuildFile; fileRef = {uid('FR::' + path)} /* {name} */; }};"
        )
    for path in kb_sources:
        name = Path(path).name
        build_files_lines.append(
            f"\t\t{uid('BF::KB::' + path)} /* {name} in Sources */ = {{isa = PBXBuildFile; fileRef = {uid('FR::' + path)} /* {name} */; }};"
        )

    # PBXFileReference section
    file_ref_lines = [
        f"\t\t{id_app_product} /* FrasesProntas.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = FrasesProntas.app; sourceTree = BUILT_PRODUCTS_DIR; }};",
        f"\t\t{id_kb_product} /* FrasesProntasTeclado.appex */ = {{isa = PBXFileReference; explicitFileType = \"wrapper.app-extension\"; includeInIndex = 0; path = FrasesProntasTeclado.appex; sourceTree = BUILT_PRODUCTS_DIR; }};",
        f"\t\t{id_assets_fileref} /* Assets.xcassets */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = App/Assets.xcassets; sourceTree = \"<group>\"; }};",
    ]
    for path in all_swift:
        name = Path(path).name
        file_ref_lines.append(
            f"\t\t{uid('FR::' + path)} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = \"{path}\"; sourceTree = \"<group>\"; }};"
        )
    for path in config_files:
        name = Path(path).name
        ftype = "text.plist.xml" if path.endswith(".plist") else "text.plist.entitlements"
        file_ref_lines.append(
            f"\t\t{uid('FR::' + path)} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = {ftype}; path = \"{path}\"; sourceTree = \"<group>\"; }};"
        )

    # Groups por pasta
    def group_children(paths: list[str], extra_ids: list[str] | None = None) -> str:
        items = [f"\t\t\t\t{uid('FR::' + p)} /* {Path(p).name} */," for p in paths]
        if extra_ids:
            items.extend(extra_ids)
        return "\n".join(items)

    id_grp_app = uid("Group::App")
    id_grp_kb = uid("Group::KeyboardExtension")
    id_grp_shared = uid("Group::Shared")
    id_grp_data = uid("Group::Data")
    id_grp_services = uid("Group::Services")

    app_src_refs = "\n".join(f"\t\t\t\t{uid('BF::App::' + p)} /* {Path(p).name} in Sources */," for p in app_sources)
    kb_src_refs = "\n".join(f"\t\t\t\t{uid('BF::KB::' + p)} /* {Path(p).name} in Sources */," for p in kb_sources)

    pbxproj = f"""// !$*UTF8*$!
{{
	archiveVersion = 1;
	classes = {{
	}};
	objectVersion = 56;
	objects = {{

/* Begin PBXBuildFile section */
{chr(10).join(build_files_lines)}
/* End PBXBuildFile section */

/* Begin PBXContainerItemProxy section */
		{id_container_proxy} /* PBXContainerItemProxy */ = {{
			isa = PBXContainerItemProxy;
			containerPortal = {id_project} /* Project object */;
			proxyType = 1;
			remoteGlobalIDString = {id_kb_target};
			remoteInfo = FrasesProntasTeclado;
		}};
/* End PBXContainerItemProxy section */

/* Begin PBXCopyFilesBuildPhase section */
		{id_app_embed_phase} /* Embed Foundation Extensions */ = {{
			isa = PBXCopyFilesBuildPhase;
			buildActionMask = 2147483647;
			dstPath = "";
			dstSubfolderSpec = 13;
			files = (
				{id_kb_embed_buildfile} /* FrasesProntasTeclado.appex in Embed Foundation Extensions */,
			);
			name = "Embed Foundation Extensions";
			runOnlyForDeploymentPostprocessing = 0;
		}};
/* End PBXCopyFilesBuildPhase section */

/* Begin PBXFileReference section */
{chr(10).join(file_ref_lines)}
/* End PBXFileReference section */

/* Begin PBXFrameworksBuildPhase section */
		{id_app_frameworks_phase} /* Frameworks */ = {{
			isa = PBXFrameworksBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
		{id_kb_frameworks_phase} /* Frameworks */ = {{
			isa = PBXFrameworksBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
/* End PBXFrameworksBuildPhase section */

/* Begin PBXGroup section */
		{id_main_group} = {{
			isa = PBXGroup;
			children = (
				{id_grp_app} /* App */,
				{id_grp_kb} /* KeyboardExtension */,
				{id_grp_shared} /* Shared */,
				{id_grp_data} /* Data */,
				{id_grp_services} /* Services */,
				{id_config_group} /* Config */,
				{id_frameworks_group} /* Frameworks */,
				{id_products_group} /* Products */,
			);
			sourceTree = "<group>";
		}};
		{id_grp_app} /* App */ = {{
			isa = PBXGroup;
			children = (
{group_children(app_swift, [f"\t\t\t\t{id_assets_fileref} /* Assets.xcassets */,"])}
			);
			name = App;
			sourceTree = "<group>";
		}};
		{id_grp_kb} /* KeyboardExtension */ = {{
			isa = PBXGroup;
			children = (
{group_children(kb_swift)}
			);
			name = KeyboardExtension;
			sourceTree = "<group>";
		}};
		{id_grp_shared} /* Shared */ = {{
			isa = PBXGroup;
			children = (
{group_children(shared_swift)}
			);
			name = Shared;
			sourceTree = "<group>";
		}};
		{id_grp_data} /* Data */ = {{
			isa = PBXGroup;
			children = (
{group_children(data_swift)}
			);
			name = Data;
			sourceTree = "<group>";
		}};
		{id_grp_services} /* Services */ = {{
			isa = PBXGroup;
			children = (
{group_children(services_app)}
			);
			name = Services;
			sourceTree = "<group>";
		}};
		{id_config_group} /* Config */ = {{
			isa = PBXGroup;
			children = (
{group_children(config_files)}
			);
			name = Config;
			sourceTree = "<group>";
		}};
		{id_frameworks_group} /* Frameworks */ = {{
			isa = PBXGroup;
			children = (
			);
			name = Frameworks;
			sourceTree = "<group>";
		}};
		{id_products_group} /* Products */ = {{
			isa = PBXGroup;
			children = (
				{id_app_product} /* FrasesProntas.app */,
				{id_kb_product} /* FrasesProntasTeclado.appex */,
			);
			name = Products;
			sourceTree = "<group>";
		}};
/* End PBXGroup section */

/* Begin PBXNativeTarget section */
		{id_app_target} /* FrasesProntas */ = {{
			isa = PBXNativeTarget;
			buildConfigurationList = {id_app_cfg_list} /* Build configuration list for PBXNativeTarget "FrasesProntas" */;
			buildPhases = (
				{id_app_sources_phase} /* Sources */,
				{id_app_frameworks_phase} /* Frameworks */,
				{id_app_resources_phase} /* Resources */,
				{id_app_embed_phase} /* Embed Foundation Extensions */,
			);
			buildRules = (
			);
			dependencies = (
				{id_target_dep} /* PBXTargetDependency */,
			);
			name = FrasesProntas;
			productName = FrasesProntas;
			productReference = {id_app_product} /* FrasesProntas.app */;
			productType = "com.apple.product-type.application";
		}};
		{id_kb_target} /* FrasesProntasTeclado */ = {{
			isa = PBXNativeTarget;
			buildConfigurationList = {id_kb_cfg_list} /* Build configuration list for PBXNativeTarget "FrasesProntasTeclado" */;
			buildPhases = (
				{id_kb_sources_phase} /* Sources */,
				{id_kb_frameworks_phase} /* Frameworks */,
				{id_kb_resources_phase} /* Resources */,
			);
			buildRules = (
			);
			dependencies = (
			);
			name = FrasesProntasTeclado;
			productName = FrasesProntasTeclado;
			productReference = {id_kb_product} /* FrasesProntasTeclado.appex */;
			productType = "com.apple.product-type.app-extension";
		}};
/* End PBXNativeTarget section */

/* Begin PBXProject section */
		{id_project} /* Project object */ = {{
			isa = PBXProject;
			attributes = {{
				BuildIndependentTargetsInParallel = 1;
				LastSwiftUpdateCheck = 1600;
				LastUpgradeCheck = 1600;
				TargetAttributes = {{
					{id_app_target} = {{
						CreatedOnToolsVersion = 16.0;
					}};
					{id_kb_target} = {{
						CreatedOnToolsVersion = 16.0;
					}};
				}};
			}};
			buildConfigurationList = {id_proj_cfg_list} /* Build configuration list for PBXProject "FrasesProntas" */;
			compatibilityVersion = "Xcode 14.0";
			developmentRegion = "pt-BR";
			hasScannedForEncodings = 0;
			knownRegions = (
				"pt-BR",
				en,
				Base,
			);
			mainGroup = {id_main_group};
			productRefGroup = {id_products_group} /* Products */;
			projectDirPath = "";
			projectRoot = "";
			targets = (
				{id_app_target} /* FrasesProntas */,
				{id_kb_target} /* FrasesProntasTeclado */,
			);
		}};
/* End PBXProject section */

/* Begin PBXResourcesBuildPhase section */
		{id_app_resources_phase} /* Resources */ = {{
			isa = PBXResourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
				{id_assets_buildfile} /* Assets.xcassets in Resources */,
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
		{id_kb_resources_phase} /* Resources */ = {{
			isa = PBXResourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
/* End PBXResourcesBuildPhase section */

/* Begin PBXSourcesBuildPhase section */
		{id_app_sources_phase} /* Sources */ = {{
			isa = PBXSourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
{app_src_refs}
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
		{id_kb_sources_phase} /* Sources */ = {{
			isa = PBXSourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
{kb_src_refs}
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
/* End PBXSourcesBuildPhase section */

/* Begin PBXTargetDependency section */
		{id_target_dep} /* PBXTargetDependency */ = {{
			isa = PBXTargetDependency;
			target = {id_kb_target} /* FrasesProntasTeclado */;
			targetProxy = {id_container_proxy} /* PBXContainerItemProxy */;
		}};
/* End PBXTargetDependency section */

/* Begin XCBuildConfiguration section */
		{id_proj_debug} /* Debug */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
				ALWAYS_SEARCH_USER_PATHS = NO;
				CLANG_ENABLE_MODULES = YES;
				CLANG_ENABLE_OBJC_ARC = YES;
				CODE_SIGN_IDENTITY = "";
				CODE_SIGN_STYLE = Manual;
				CURRENT_PROJECT_VERSION = 1;
				DEBUG_INFORMATION_FORMAT = dwarf;
				DEVELOPMENT_TEAM = "";
				ENABLE_BITCODE = NO;
				ENABLE_DEBUG_DYLIB = NO;
				ENABLE_TESTABILITY = YES;
				GCC_OPTIMIZATION_LEVEL = 0;
				IPHONEOS_DEPLOYMENT_TARGET = 17.0;
				MARKETING_VERSION = 1.0.0;
				ONLY_ACTIVE_ARCH = YES;
				SDKROOT = iphoneos;
				SWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;
				SWIFT_OPTIMIZATION_LEVEL = "-Onone";
				SWIFT_STRICT_CONCURRENCY = minimal;
				SWIFT_VERSION = 5.0;
				TARGETED_DEVICE_FAMILY = 1;
			}};
			name = Debug;
		}};
		{id_proj_release} /* Release */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
				ALWAYS_SEARCH_USER_PATHS = NO;
				CLANG_ENABLE_MODULES = YES;
				CLANG_ENABLE_OBJC_ARC = YES;
				CODE_SIGN_IDENTITY = "";
				CODE_SIGN_STYLE = Manual;
				CURRENT_PROJECT_VERSION = 1;
				DEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";
				DEVELOPMENT_TEAM = "";
				ENABLE_BITCODE = NO;
				ENABLE_DEBUG_DYLIB = NO;
				ENABLE_NS_ASSERTIONS = NO;
				IPHONEOS_DEPLOYMENT_TARGET = 17.0;
				MARKETING_VERSION = 1.0.0;
				SDKROOT = iphoneos;
				SWIFT_COMPILATION_MODE = wholemodule;
				SWIFT_OPTIMIZATION_LEVEL = "-O";
				SWIFT_STRICT_CONCURRENCY = minimal;
				SWIFT_VERSION = 5.0;
				TARGETED_DEVICE_FAMILY = 1;
				VALIDATE_PRODUCT = YES;
			}};
			name = Release;
		}};
		{id_app_debug} /* Debug */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
				ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
				CODE_SIGN_ENTITLEMENTS = Config/App.entitlements;
				INFOPLIST_FILE = "Config/App-Info.plist";
				LD_RUNPATH_SEARCH_PATHS = (
					"$(inherited)",
					"@executable_path/Frameworks",
				);
				PRODUCT_BUNDLE_IDENTIFIER = com.lucas.frasesprontas;
				PRODUCT_NAME = FrasesProntas;
			}};
			name = Debug;
		}};
		{id_app_release} /* Release */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
				ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
				CODE_SIGN_ENTITLEMENTS = Config/App.entitlements;
				INFOPLIST_FILE = "Config/App-Info.plist";
				LD_RUNPATH_SEARCH_PATHS = (
					"$(inherited)",
					"@executable_path/Frameworks",
				);
				PRODUCT_BUNDLE_IDENTIFIER = com.lucas.frasesprontas;
				PRODUCT_NAME = FrasesProntas;
			}};
			name = Release;
		}};
		{id_kb_debug} /* Debug */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
				APPLICATION_EXTENSION_API_ONLY = YES;
				CODE_SIGN_ENTITLEMENTS = Config/Keyboard.entitlements;
				INFOPLIST_FILE = "Config/Keyboard-Info.plist";
				LD_RUNPATH_SEARCH_PATHS = (
					"$(inherited)",
					"@executable_path/Frameworks",
					"@executable_path/../../Frameworks",
				);
				PRODUCT_BUNDLE_IDENTIFIER = com.lucas.frasesprontas.teclado;
				PRODUCT_NAME = FrasesProntasTeclado;
				SKIP_INSTALL = YES;
			}};
			name = Debug;
		}};
		{id_kb_release} /* Release */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
				APPLICATION_EXTENSION_API_ONLY = YES;
				CODE_SIGN_ENTITLEMENTS = Config/Keyboard.entitlements;
				INFOPLIST_FILE = "Config/Keyboard-Info.plist";
				LD_RUNPATH_SEARCH_PATHS = (
					"$(inherited)",
					"@executable_path/Frameworks",
					"@executable_path/../../Frameworks",
				);
				PRODUCT_BUNDLE_IDENTIFIER = com.lucas.frasesprontas.teclado;
				PRODUCT_NAME = FrasesProntasTeclado;
				SKIP_INSTALL = YES;
			}};
			name = Release;
		}};
/* End XCBuildConfiguration section */

/* Begin XCConfigurationList section */
		{id_proj_cfg_list} /* Build configuration list for PBXProject "FrasesProntas" */ = {{
			isa = XCConfigurationList;
			buildConfigurations = (
				{id_proj_debug} /* Debug */,
				{id_proj_release} /* Release */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = Release;
		}};
		{id_app_cfg_list} /* Build configuration list for PBXNativeTarget "FrasesProntas" */ = {{
			isa = XCConfigurationList;
			buildConfigurations = (
				{id_app_debug} /* Debug */,
				{id_app_release} /* Release */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = Release;
		}};
		{id_kb_cfg_list} /* Build configuration list for PBXNativeTarget "FrasesProntasTeclado" */ = {{
			isa = XCConfigurationList;
			buildConfigurations = (
				{id_kb_debug} /* Debug */,
				{id_kb_release} /* Release */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = Release;
		}};
/* End XCConfigurationList section */
	}};
	rootObject = {id_project} /* Project object */;
}}
"""

    scheme = f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "1600"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{id_app_target}"
               BuildableName = "FrasesProntas.app"
               BlueprintName = "FrasesProntas"
               ReferencedContainer = "container:FrasesProntas.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{id_kb_target}"
               BuildableName = "FrasesProntasTeclado.appex"
               BlueprintName = "FrasesProntasTeclado"
               ReferencedContainer = "container:FrasesProntas.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <LaunchAction
      buildConfiguration = "Release"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{id_app_target}"
            BuildableName = "FrasesProntas.app"
            BlueprintName = "FrasesProntas"
            ReferencedContainer = "container:FrasesProntas.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
"""

    SCHEME_DIR.mkdir(parents=True, exist_ok=True)
    (PROJ_DIR / "project.pbxproj").write_text(pbxproj, encoding="utf-8")
    (SCHEME_DIR / "FrasesProntas.xcscheme").write_text(scheme, encoding="utf-8")
    print(f"Generated project.pbxproj ({len(app_sources)} app swift files, {len(kb_sources)} keyboard swift files)")
    print(f"Generated FrasesProntas.xcscheme")


if __name__ == "__main__":
    generate()
