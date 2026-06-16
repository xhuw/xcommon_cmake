# Troubleshooting and native builds

Use this file when an xcommon_cmake configure/build is failing, or when you need a host-CPU build instead of an xcore build. For the full variable/function surface, see [api-reference](api-reference.md). For normal app structure and app `CMakeLists.txt` patterns, see [applications](applications.md).

## Software requirements and environment

Minimum tool versions:

- CMake >= 3.21
- Git >= 2.25
- XTC Tools >= 15.2.1

`XMOS_CMAKE_PATH` must resolve to the directory that contains `xcommon.cmake`.

- With XTC 15.3.0 and newer, `xcommon_cmake` is bundled with XTC, and the XTC tools environment should provide `XMOS_CMAKE_PATH`.
- With older XTC releases, set it yourself before running CMake.

Examples:

```console
# Linux/macOS
export XMOS_CMAKE_PATH=/path/to/xcommon_cmake

# Windows
set XMOS_CMAKE_PATH=C:\path\to\xcommon_cmake
```

Typical build flow:

```console
cmake -G "Unix Makefiles" -B build
cd build
xmake
```

If the first configure was run in a bad environment, delete `build/` before retrying.

## Common errors

### `include could not find requested file: /xcommon.cmake`

Symptom:

```console
CMake Error at CMakeLists.txt:2 (include):
  include could not find requested file:

    /xcommon.cmake
```

Cause:

- The XTC tools environment was not loaded, so `XMOS_CMAKE_PATH` was unset or wrong.

Fix:

1. Delete the existing `build/` directory.
2. Load the XTC tools environment.
3. Re-run `cmake`.

## `CMAKE_MAKE_PROGRAM is not set`

Symptom:

```console
CMake Error: CMake was unable to find a build program corresponding to "Unix Makefiles".  CMAKE_MAKE_PROGRAM is not set.  You probably need to select a different build tool.
```

Cause:

- The first configure ran in an incorrectly configured environment where the expected make program was unavailable.

Fix:

1. Delete the existing `build/` directory.
2. Fix the environment so the XTC tools setup is loaded correctly.
3. Re-run `cmake`.

## `-Xmapper` options do not work

Symptom:

```console
xcc: MAPFILE: No such file or directory
```

Cause:

- CMake de-duplicates list elements in compiler option lists.
- A legacy sequence like `-Xmapper --map -Xmapper MAPFILE` loses the second `-Xmapper`, so the option pair becomes invalid.

Fix:

- Use the `SHELL:` prefix so each pair is preserved as intended.

```cmake
set(APP_COMPILER_FLAGS "SHELL:-Xmapper --map" "SHELL:-Xmapper MAPFILE")
```

This pattern also applies to other repeated multi-word options that must survive CMake list handling.

## Dependency clone fails with `Permission denied (publickey)`

Symptom:

```console
Cloning into '<repository-name>'...
git@github.com: Permission denied (publickey).
fatal: Could not read from remote repository.

Please make sure you have the correct access rights
and the repository exists.
```

Cause:

- SSH-based clone was attempted, but the SSH agent was not running, or the key was locked/unavailable.

Fix:

1. Start `ssh-agent` if needed.
2. Ensure the required SSH key is loaded and unlocked.
3. Re-run `cmake`.

If you need the dependency string formats and clone-location rules, see [api-reference](api-reference.md).

## Project always rebuilds on Windows

Cause:

- There is an underlying XPP issue on Windows when XTC is installed in a path containing spaces.

Fix:

- Install XTC in a path without spaces.
- Avoid the default `Program Files` install path if this issue appears.

## Native (host CPU) builds

Use native builds when you want to build for the host CPU instead of an xcore target, for example to run unit tests or algorithm checks faster on the host.

Important limits:

- Not all modules support native builds.
- Native builds still use xcommon_cmake dependency handling and target generation, but they skip xcore-specific toolchain and target handling.

### Configure and build

```console
cmake -G "Unix Makefiles" -B build -D BUILD_NATIVE=ON
cd build
xmake
```

Verified behavior from the build logic and tests:

- `APP_HW_TARGET` is not required when `BUILD_NATIVE=ON`.
- xcore target flags such as `-target=${APP_HW_TARGET}` are skipped.
- xcore architecture probing is skipped.
- `APP_BUILD_ARCH` becomes the host processor (`${CMAKE_HOST_SYSTEM_PROCESSOR}`).
- Static libraries also skip xcore `-march` handling in native mode.

### Conditional configuration for xcore vs host builds

If one app/library supports both modes, branch on `BUILD_NATIVE` before calling `XMOS_REGISTER_*()`.

```cmake
cmake_minimum_required(VERSION 3.21)
include($ENV{XMOS_CMAKE_PATH}/xcommon.cmake)
project(app)

set(APP_HW_TARGET XCORE-AI-EXPLORER)

if(NOT BUILD_NATIVE)
    # xcore build settings
    set(APP_COMPILER_FLAGS -Os -mno-dual-issue)
else()
    # host build settings
    set(APP_COMPILER_FLAGS -O2)
endif()

XMOS_REGISTER_APP()
```

Notes:

- It is fine to leave `APP_HW_TARGET` set and ignore it in native mode.
- If you write conditional logic around output handling or compiler flags, prefer `BUILD_NATIVE` and `APP_BUILD_ARCH` over hard-coding host assumptions.
- Keep all xcommon variables set before `XMOS_REGISTER_APP()`, `XMOS_REGISTER_MODULE()`, or `XMOS_REGISTER_STATIC_LIB()`.

## Quick recovery checklist

When a build breaks unexpectedly:

1. Confirm the XTC environment is loaded.
2. Confirm `XMOS_CMAKE_PATH` points to the directory containing `xcommon.cmake`.
3. Delete `build/` if the first configure used the wrong environment.
4. Re-run `cmake -G "Unix Makefiles" -B build`.
5. Re-run `xmake`.
6. If the failure is dependency-related, check SSH agent/key state.
7. If building natively, confirm the relevant modules actually support `BUILD_NATIVE=ON`.
