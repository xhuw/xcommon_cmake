# API reference

Authoritative lookup for xcommon_cmake variables, functions, options, and defaults. For workflows and examples, see [applications](applications.md), [modules](modules.md), [static-libraries](static-libraries.md), and [dependencies](dependencies.md).

## Core rules

- Set all `APP_*`, `LIB_*`, and `LIB_ARCHIVE_*` variables **before** calling `XMOS_REGISTER_*()`.
- Quote `*_DEPENDENT_MODULES` entries, especially when using `name(version)` syntax.
- `XMOS_CMAKE_PATH` must be set in the environment so `include($ENV{XMOS_CMAKE_PATH}/xcommon.cmake)` works.
- `XMOS_SANDBOX_DIR` is required only when dependency resolution is needed.
- Some entries below are **source-supported / lightly documented** rather than prominent in the upstream docs: `SOURCE_FILES_<config>`, `XMOS_DEP_DIR_<module>`, `FULL_MANIFEST`, and deprecated `XMOS_DEPS_ROOT_DIR`.

## Required CMake header

Use this at the top of every application or static-library `CMakeLists.txt`:

```cmake
cmake_minimum_required(VERSION 3.21)
include($ENV{XMOS_CMAKE_PATH}/xcommon.cmake)
project(<name>)
```

## Functions

| Function | Use | What it does |
| --- | --- | --- |
| `XMOS_REGISTER_APP()` | Application `CMakeLists.txt` | Creates app target(s), adds app sources, applies compiler flags/configs, writes manifest entry, resolves dependencies, checks optional headers, and adds PCA commands when enabled. |
| `XMOS_REGISTER_MODULE()` | `lib_build_info.cmake` for source modules | Checks major-version compatibility, resolves module dependencies recursively, applies module compile flags, adds module sources/includes to all app targets, and writes manifest entry. |
| `XMOS_REGISTER_STATIC_LIB()` | `lib_build_info.cmake` for static libraries | In archive-build mode, builds archive target(s), applies archive flags, resolves dependencies, and writes manifest entry; in app-build mode, links prebuilt archive(s) plus any extra module-style sources into app targets. |

## Environment and inputs

| Name | Meaning |
| --- | --- |
| `XMOS_CMAKE_PATH` | Required environment variable pointing at the `xcommon_cmake` directory; used by the required `include(...)` line and toolchain loading. |
| `XMOS_SANDBOX_DIR` | Root of the sandbox used to locate or clone dependencies; normalize this relative to the current project where possible. |
| `XMOS_DEPS_ROOT_DIR` | Deprecated alias for `XMOS_SANDBOX_DIR`; source still accepts it and warns before copying it into `XMOS_SANDBOX_DIR` when needed. |

## Application variables

### Required

| Variable | Meaning / default / notes |
| --- | --- |
| `APP_HW_TARGET` | xcore target name or `.xn` filename; if given a filename, xcommon_cmake searches downward from the app dir for the first match. Required for xcore builds, not for pure `BUILD_NATIVE=ON` builds. |
| `XMOS_SANDBOX_DIR` | Sandbox root; required only when `APP_DEPENDENT_MODULES` is non-empty. |

### Optional

| Variable | Meaning / default / notes |
| --- | --- |
| `APP_ASM_SRCS` | Assembly sources relative to the app dir; default: recursively glob `src/**/*.S`; set `""` to disable ASM sources. |
| `APP_C_SRCS` | C sources relative to the app dir; default: recursively glob `src/**/*.c`; set `""` to disable C sources. |
| `APP_CXX_SRCS` | C++ sources relative to the app dir; default: recursively glob `src/**/*.cpp`; set `""` to disable C++ sources. |
| `APP_XC_SRCS` | XC sources relative to the app dir; default: recursively glob `src/**/*.xc`; set `""` to disable XC sources. |
| `APP_XSCOPE_SRCS` | xscope config files relative to the app dir; default: recursively glob `src/**/*.xscope`; set `""` to disable xscope inputs. |
| `APP_INCLUDES` | Extra include directories added to app target(s); default: empty. |
| `APP_COMPILER_FLAGS` | Compile/link flags applied to all app sources unless overridden by file-specific flags; also the place for `-D` defines; default: empty. |
| `APP_COMPILER_FLAGS_<config>` | Per-config compile/link flags; also defines build configs when `<config>` is discovered. Default: empty. Config targets are named `<project>_<config>`. |
| `APP_COMPILER_FLAGS_<filename>` | File-specific compile flags matched by basename only (for every source with that filename under the app); default: empty. |
| `APP_DEPENDENT_MODULES` | Direct dependencies only; quote entries; default: empty list. Accepts dependency strings like `"lib_i2c(6.1.1)"`. |
| `APP_DEPENDENT_ARCHIVES` | Static library archives to link into all app configs; each archive’s owning static-lib repo must also appear in `APP_DEPENDENT_MODULES`; default: empty. May be a library name (single-archive repo) or specific archive name. |
| `APP_DEPENDENT_ARCHIVES_<config>` | Config-specific archive list for one app config; default: empty. |
| `APP_PCA_ENABLE` | `ON`/`OFF`; enables Pre-Compilation Analysis for XC sources on xcore builds; default: `OFF`. |
| `SOURCE_FILES_<config>` | Source-supported config filter: source files used only in one config. Any config name seen here is added to the build config list even if no `APP_COMPILER_FLAGS_<config>` exists. |
| `XMOS_DEP_DIR_<module>` | Source-supported per-dependency location override; points to the root of a specific dependency repo instead of `${XMOS_SANDBOX_DIR}/<module>`. |

## Module variables

### Required

| Variable | Meaning / default / notes |
| --- | --- |
| `LIB_NAME` | Module name used by dependents, typically `lib_foo`. |
| `LIB_VERSION` | Three-part module version string, for example `1.2.3`. |
| `LIB_INCLUDES` | Include directories relative to the module dir; no implicit default include path is added for you. |
| `LIB_DEPENDENT_MODULES` | Direct dependencies only; quote entries; set to `""` when there are no dependencies. |

### Optional

| Variable | Meaning / default / notes |
| --- | --- |
| `LIB_ASM_SRCS` | Assembly sources relative to the module dir; default: recursively glob `src/**/*.S`; set `""` to disable. |
| `LIB_C_SRCS` | C sources relative to the module dir; default: recursively glob `src/**/*.c`; set `""` to disable. |
| `LIB_CXX_SRCS` | C++ sources relative to the module dir; default: recursively glob `src/**/*.cpp`; set `""` to disable. |
| `LIB_XC_SRCS` | XC sources relative to the module dir; default: recursively glob `src/**/*.xc`; set `""` to disable. |
| `LIB_XSCOPE_SRCS` | xscope config files relative to the module dir; default: recursively glob `src/**/*.xscope`; set `""` to disable. |
| `LIB_COMPILER_FLAGS` | Compile flags for all module sources unless overridden by file-specific flags; also used for `-D` defines; default: empty. |
| `LIB_COMPILER_FLAGS_<filename>` | File-specific compile flags matched by basename only across module sources; default: empty. Source supports this directly. |
| `LIB_OPTIONAL_HEADERS` | Optional headers that may exist in an app or another module; when present, xcommon_cmake defines `__<name>_h_exists__`. Default: empty. Every `lib_foo` also gets auto-optional header `foo_conf.h`. |

## Static library variables

Static libraries have two modes:

- **Archive-build mode**: `XMOS_REGISTER_STATIC_LIB()` builds `.a` files from `libsrc/`.
- **App-build mode**: the same static-lib repo is consumed as a dependency; module-style `LIB_*` variables apply only to any extra source files in that repo, while the archive itself is linked, not rebuilt.

### Archive-build variables

| Variable | Meaning / default / notes |
| --- | --- |
| `LIB_ARCHIVES` | Archive names to build; default: one archive named from `LIB_NAME`. |
| `LIB_ARCHIVE_ARCHS` | Architectures to build for; default: `xs3a` when neither this nor `LIB_ARCHIVE_ARCHS_<archive>` is set. |
| `LIB_ARCHIVE_ARCHS_<archive>` | Per-archive architecture override; falls back to `LIB_ARCHIVE_ARCHS`, then default `xs3a`. |
| `LIB_ARCHIVE_ASM_SRCS` | Assembly sources relative to the static-lib dir; default: recursively glob `libsrc/**/*.S`; set `""` to disable. |
| `LIB_ARCHIVE_C_SRCS` | C sources relative to the static-lib dir; default: recursively glob `libsrc/**/*.c`; set `""` to disable. |
| `LIB_ARCHIVE_CXX_SRCS` | C++ sources relative to the static-lib dir; default: recursively glob `libsrc/**/*.cpp`; set `""` to disable. |
| `LIB_ARCHIVE_XC_SRCS` | XC sources relative to the static-lib dir; default: recursively glob `libsrc/**/*.xc`; set `""` to disable. |
| `LIB_ARCHIVE_INCLUDES` | Include directories used when compiling archive sources; default: empty. |
| `LIB_ARCHIVE_COMPILER_FLAGS` | Compile flags applied to archive builds; default: empty. |
| `LIB_ARCHIVE_COMPILER_FLAGS_<archive>` | Per-archive compile flag override/addition; default: empty. |
| `LIB_ARCHIVE_DEPENDENT_MODULES` | Direct dependencies needed to build the archive; quote entries; set to `""` when none. |
| `XMOS_SANDBOX_DIR` | Sandbox root; required only when `LIB_ARCHIVE_DEPENDENT_MODULES` is non-empty. Must be set before `XMOS_REGISTER_STATIC_LIB()`. |

### App-build mode reuse

When a static library is used as an app dependency, it reuses the same `LIB_NAME`, `LIB_VERSION`, `LIB_INCLUDES`, `LIB_*_SRCS`, `LIB_XSCOPE_SRCS`, `LIB_COMPILER_FLAGS`, `LIB_COMPILER_FLAGS_<filename>`, `LIB_OPTIONAL_HEADERS`, and `LIB_DEPENDENT_MODULES` variables as a normal [module](modules.md). Those affect only any extra source files in the static-lib repo; archive selection/linking is driven from the application via `APP_DEPENDENT_ARCHIVES` or `APP_DEPENDENT_ARCHIVES_<config>`.

## Output variables

These are set by xcommon_cmake so custom CMake code can inspect the configured build.

| Variable | Meaning |
| --- | --- |
| `APP_BUILD_ARCH` | Application build architecture. For xcore builds it is inferred from `xcc -dumpmachine`; for native builds it is `${CMAKE_HOST_SYSTEM_PROCESSOR}`. Static-library archive builds also reuse this internally per archive arch. |
| `APP_BUILD_TARGETS` | List of app targets created by `XMOS_REGISTER_APP()`, or archive targets created in static-lib archive-build mode. Useful for attaching custom target behavior. |
| `XCOMMON_CMAKE_VER` | xcommon_cmake version string; compare with CMake `VERSION_*` operators, for example `if(XCOMMON_CMAKE_VER VERSION_GREATER_EQUAL 1.1.0)`. |

## Command-line `-D` options

Pass these to the configure step, for example:

```console
cmake -G "Unix Makefiles" -B build -D BUILD_NATIVE=ON
```

| Option | Meaning |
| --- | --- |
| `BUILD_NATIVE` | Build for the host CPU instead of an xcore target. In this mode `APP_HW_TARGET` is not required. |
| `DEPS_CLONE_SHALLOW` | Shallow-clone missing dependency repos (`--depth=1`) instead of fetching full history. |
| `FULL_MANIFEST` | Source-supported manifest expansion: adds the `Depends_on` column to `build/manifest.txt`. |

## Conventions and defaults

| Topic | Behavior |
| --- | --- |
| Minimum CMake | `3.21`. |
| Default app/module source root | `src/`. |
| Default static-archive source root | `libsrc/`. |
| Globbed file types | `.xc`, `.c`, `.cpp`, `.S`, `.xscope` (recursive under the default source root when explicit source lists are omitted). |
| Default app output | Default config executable goes to `bin/` beside the app `CMakeLists.txt`. |
| Config app output | Config-specific executable goes to `bin/<config>/` and is normally named `<project>_<config>.xe`. |
| Static archive output | `lib/<arch>/` beside the static-lib `CMakeLists.txt` / `lib_build_info.cmake`; archive filename uses the archive name or `LIB_NAME`. |
| Manifest output | `build/manifest.txt` in the CMake binary dir. |
| PCA scratch output | `.build*/` beside the app source tree, including `pca.xml` and per-source `*.pca.xml` files. |
| Make generator | Docs and source assume `cmake -G "Unix Makefiles" -B build`; if that generator is selected and `make` is missing, xcommon_cmake sets `CMAKE_MAKE_PROGRAM` to `xmake`. |
| Usual build/run | `cmake -G "Unix Makefiles" -B build`, then `cd build && xmake`, then run with `xsim bin/<name>.xe` (or hardware tooling such as `xrun` when appropriate). |

## Related references

- [applications](applications.md)
- [modules](modules.md)
- [static-libraries](static-libraries.md)
- [dependencies](dependencies.md)
