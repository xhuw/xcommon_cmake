---
name: xcommon-cmake
description: Explains how to create, modify, and debug XMOS xcore applications, modules, and static libraries that use the xcommon_cmake build system. Use when creating or modifying an xcommon_cmake application or library, editing `CMakeLists.txt` or `lib_build_info.cmake`, setting `APP_*/LIB_*` variables, calling `XMOS_REGISTER_APP()`, `XMOS_REGISTER_MODULE()`, or `XMOS_REGISTER_STATIC_LIB()`, building xcore targets with `xmake`/`xsim`, or setting up dependency fetching and sandbox paths.
---

# xcommon-cmake

## What it is

XCommon CMake is the CMake-based build system for XMOS xcore applications and libraries.
It configures builds with CMake, fetches missing git dependencies into a sandbox, and builds with `xmake`.
Typical outputs are application `.xe` files in `bin/` and static archives in `lib/<arch>/`.

## Core model

There are three component types:
- **Application**: app-specific sources in `sw_*/app_*`, built with `XMOS_REGISTER_APP()`.
- **Module**: source library in `lib_*`, described by `lib_build_info.cmake`, added with `XMOS_REGISTER_MODULE()`.
- **Static library**: `lib_*` that ships or builds `.a` archives, described by `XMOS_REGISTER_STATIC_LIB()`.

XCommon CMake assumes a **sandbox** root holding app and library repos side by side.
Dependencies are usually cloned to `${XMOS_SANDBOX_DIR}/lib_foo`, with the actual module content at `lib_foo/lib_foo/{api,src,lib_build_info.cmake}`.

## Config files

| File | Used for | Entry point |
| --- | --- | --- |
| `CMakeLists.txt` | Application build setup | `XMOS_REGISTER_APP()` |
| `lib_build_info.cmake` | Module metadata and sources | `XMOS_REGISTER_MODULE()` |
| `lib_build_info.cmake` | Static-library archive metadata | `XMOS_REGISTER_STATIC_LIB()` |
| `CMakeLists.txt` | Static-library archive build wrapper | includes `lib_build_info.cmake` |

## Required header

Every application or static-library `CMakeLists.txt` starts with:

```cmake
cmake_minimum_required(VERSION 3.21)
include($ENV{XMOS_CMAKE_PATH}/xcommon.cmake)
project(<name>)
```

## Key rules

- Set all `APP_*`, `LIB_*`, and `LIB_ARCHIVE_*` variables **before** `XMOS_REGISTER_*()`.
- Quote `*_DEPENDENT_MODULES` entries, e.g. `"lib_i2c(6.1.1)"`, because versions use parentheses.
- `XMOS_CMAKE_PATH` must point at the `xcommon_cmake` directory; XTC tool environment setup normally provides this.
- `XMOS_SANDBOX_DIR` is required only when the app or library has dependencies to fetch or resolve.
- Only list **direct** dependencies in `APP_DEPENDENT_MODULES` or `LIB_DEPENDENT_MODULES`; sub-dependencies come from each dependency's own `lib_build_info.cmake`.

## Minimal hello world

`CMakeLists.txt`

```cmake
cmake_minimum_required(VERSION 3.21)
include($ENV{XMOS_CMAKE_PATH}/xcommon.cmake)
project(hello_world)

set(APP_HW_TARGET XCORE-AI-EXPLORER)

XMOS_REGISTER_APP()
```

`src/main.c`

```c
#include <stdio.h>

int main() {
    printf("Hello world!\n");
    return 0;
}
```

Build and run:

```console
cmake -G "Unix Makefiles" -B build
cd build
xmake
cd ..
xsim bin/hello_world.xe
```

## References

- [Applications](references/applications.md) — Read for app layout, app variables, configs, source selection, target/XN handling, PCA, and output paths.
- [Modules](references/modules.md) — Read for `lib_build_info.cmake`, required module variables, includes, sources, optional headers, and module-to-module dependencies.
- [Static libraries](references/static-libraries.md) — Read for archive builds, `LIB_ARCHIVE_*` variables, per-arch outputs, and linking archives into apps.
- [Dependencies](references/dependencies.md) — Read for sandbox layout, dependency string formats, git fetch behavior, multi-app repos, manifests, and `XMOS_DEP_DIR_<name>` overrides.
- [API reference](references/api-reference.md) — Read for the complete variable/function list and command-line options such as `BUILD_NATIVE`, `DEPS_CLONE_SHALLOW`, and `FULL_MANIFEST`.
- [Troubleshooting](references/troubleshooting.md) — Read when CMake cannot include `xcommon.cmake`, `xmake` is not detected, dependency clones fail, or compiler options behave unexpectedly.

`assets/` holds minimal copy-paste templates for common app, module, static-library, and multi-app starting points.
