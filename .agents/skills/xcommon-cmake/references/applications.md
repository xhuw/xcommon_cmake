# Applications

Use this when creating or editing an xcommon_cmake application (`sw_*/app_*`). Start from the minimal template at [`../assets/app_CMakeLists.txt`](../assets/app_CMakeLists.txt).

## App `CMakeLists.txt` anatomy

Every application `CMakeLists.txt` starts with the required header:

```cmake
cmake_minimum_required(VERSION 3.21)
include($ENV{XMOS_CMAKE_PATH}/xcommon.cmake)
project(my_app)
```

Then set application variables, then call `XMOS_REGISTER_APP()`.

```cmake
cmake_minimum_required(VERSION 3.21)
include($ENV{XMOS_CMAKE_PATH}/xcommon.cmake)
project(hello)

set(APP_HW_TARGET XCORE-AI-EXPLORER)

XMOS_REGISTER_APP()
```

Rules:

- `project(<name>)` sets the base output name.
- `APP_HW_TARGET` is required for normal xcore builds.
  - Named target example: `set(APP_HW_TARGET XCORE-AI-EXPLORER)`
  - Local XN file example: `set(APP_HW_TARGET xk-audio-316-mc.xn)`
- If `APP_HW_TARGET` is a filename, xcommon_cmake searches the application directory tree and uses the first matching file.
- `XMOS_SANDBOX_DIR` is required only when the app has dependencies.
- Set all `APP_*` / `XMOS_*` variables before `XMOS_REGISTER_APP()`.
- `XMOS_CMAKE_PATH` must be set in the environment so `include($ENV{XMOS_CMAKE_PATH}/xcommon.cmake)` works.

Dependency-related application variables:

```cmake
set(XMOS_SANDBOX_DIR ${CMAKE_CURRENT_LIST_DIR}/../..)
set(APP_DEPENDENT_MODULES "lib_i2c(6.1.1)"
                          "lib_i2s(5.0.0)")
```

Quote `APP_DEPENDENT_MODULES` entries when they include version/location syntax. See [dependencies](dependencies.md). If the app links static-library archives, see [static libraries](static-libraries.md).

## Source selection

By default, xcommon_cmake recursively discovers sources under `src/`:

- `*.xc` via `APP_XC_SRCS`
- `*.c` via `APP_C_SRCS`
- `*.cpp` via `APP_CXX_SRCS`
- `*.S` via `APP_ASM_SRCS`
- `*.xscope` via `APP_XSCOPE_SRCS`

If you do not set the variable, xcommon_cmake globs that language/config type automatically. If you do set it, paths are relative to the application directory.

```cmake
set(APP_XC_SRCS  src/main.xc src/feature0/worker.xc)
set(APP_C_SRCS   src/legacy/glue.c)
set(APP_CXX_SRCS src/feature1/model.cpp)
set(APP_ASM_SRCS src/startup.S)
set(APP_INCLUDES src src/feature0/include)
```

Use an empty string to disable a language completely. Verified by `tests/glob_override/app_glob_override/CMakeLists.txt`:

```cmake
set(APP_XC_SRCS src/main.xc src/src0/src0.xc)
set(APP_CXX_SRCS src/src1/src1.cpp)
set(APP_C_SRCS "")
set(APP_ASM_SRCS src/src0/src0.S)
```

Notes:

- `APP_INCLUDES` adds include directories for application sources.
- Source overrides affect only the application. Module and static-library sources are configured in their own metadata; see [static libraries](static-libraries.md).

## Compiler flags hierarchy

Application flag layers are:

1. `APP_COMPILER_FLAGS` for a default, no-config build.
2. `APP_COMPILER_FLAGS_<config>` for a named build config.
3. `APP_COMPILER_FLAGS_<filename>` for a specific source filename.

### Shared/default flags

```cmake
set(APP_COMPILER_FLAGS -g -O3 -Wall -DMY_DEF=123)
```

If no named configs exist, these flags apply to the single output target.

### Config-specific flags

```cmake
set(APP_COMPILER_FLAGS_config0 -DMSG_NUM=0)
set(APP_COMPILER_FLAGS_config1 -DMSG_NUM=1)
```

Verified behavior:

- Configs are discovered from `APP_COMPILER_FLAGS_<config>` and `SOURCE_FILES_<config>`.
- `APP_COMPILER_FLAGS_<config>` is used for that config target.
- `APP_COMPILER_FLAGS` is **not** inherited by config targets. The `tests/build_configs` case sets `APP_COMPILER_FLAGS -DMSG=ERROR` and still produces `config1` / `config2` outputs from the config-specific flags.

### File-specific flags

```cmake
set(APP_COMPILER_FLAGS -DFLAG0=0)
set(APP_COMPILER_FLAGS_test.xc -UFLAG0 -DFLAG1=1)
set(APP_COMPILER_FLAGS_flag2.c -DFLAG2=2)
```

Rules verified by `tests/file_specific_flags` and `tests/file_specific_flags_configs`:

- Match on basename only, not full path.
- The file-specific flags are applied at source-file level, so they come after target-wide flags.
- This lets you undo earlier defines, for example `-UFLAG0` after `APP_COMPILER_FLAGS -DFLAG0=0`.
- In config builds, file-specific flags still apply on top of the config target’s flags.

This basename matching applies to every source in the application tree with that filename.

### `SHELL:` gotcha for `-Xmapper`

CMake de-duplicates options, which breaks paired flags such as `-Xmapper --map -Xmapper MAPFILE` unless you force shell grouping.

Use:

```cmake
set(APP_COMPILER_FLAGS "SHELL:-Xmapper --map"
                       "SHELL:-Xmapper MAPFILE")
```

For the full variable list, see [api-reference](api-reference.md).

## Build configs and outputs

### How configs are created

Actual source behavior:

- `APP_COMPILER_FLAGS_<config>` creates a config.
- `SOURCE_FILES_<config>` also creates a config.
- If neither exists, xcommon_cmake creates an internal `DEFAULT` config and emits a single non-suffixed output target.
- `APP_DEPENDENT_ARCHIVES_<config>` does **not** create a config by itself; it only selects archives for a config that already exists. See [static libraries](static-libraries.md).

### Output names

No named configs:

- target name: `<project>`
- output path: `bin/<project>.xe`

Named configs:

- target name: `<project>_<config>`
- output path: `bin/<config>/<project>_<config>.xe`

Example from the docs:

```cmake
project(cfgs)
set(APP_HW_TARGET XCORE-AI-EXPLORER)
set(APP_COMPILER_FLAGS_config0 -DMSG_NUM=0)
set(APP_COMPILER_FLAGS_config1 -DMSG_NUM=1)
```

Build products:

```text
bin/config0/cfgs_config0.xe
bin/config1/cfgs_config1.xe
```

### Building one config

Build everything:

```console
cmake -G "Unix Makefiles" -B build
cd build
xmake
```

If the app was configured from its own directory, you can build one config with:

```console
xmake config1
```

## `SOURCE_FILES_<config>`

`SOURCE_FILES_<config>` lets one config use a different subset of sources.

```cmake
set(APP_COMPILER_FLAGS_config1 -DMSG=config1 -DCFG=1)
set(APP_COMPILER_FLAGS_config2 -DMSG=config2 -DCFG=2)
set(APP_COMPILER_FLAGS_config3 -DMSG=config3 -DCFG=3)

set(SOURCE_FILES_config1 src/config1.xc src/config1a.xc)
set(SOURCE_FILES_config2 src/config2.xc)
```

Behavior verified by `tests/source_files_bin`:

- Each config starts from the default application source set.
- If another config explicitly claims a file in its `SOURCE_FILES_<config>`, that file is removed from the current config.
- A config with no `SOURCE_FILES_<config>` entry keeps the remaining default source set.

Verified outputs:

- `config1` runs `config1.xc` and `config1a.xc`
- `config2` runs `config2.xc`
- `config3` falls back to the default source set and runs `test.xc`

Use this when a config needs different top-level sources, not just different flags.

## xscope sources

`APP_XSCOPE_SRCS` controls which `.xscope` files are passed to the build.

```cmake
set(APP_XSCOPE_SRCS src/config.xscope)
```

If unset, xcommon_cmake recursively globs `src/**/*.xscope`. This is verified by the paired `tests/xscope_file/app_xscope_src` and `tests/xscope_file/app_xscope_glob` cases.

If a required `.xscope` file is missing from the build inputs, compilation/linking fails. Use the explicit variable when you want no ambiguity.

## Generated source files

If you need generated application sources, register the app first, then add the generated file to each configured target using `APP_BUILD_TARGETS`.

Generate into `${CMAKE_BINARY_DIR}` (or a subdirectory under it), not into the source tree.

```cmake
set(APP_HW_TARGET XCORE-AI-EXPLORER)

XMOS_REGISTER_APP()

file(MAKE_DIRECTORY ${CMAKE_BINARY_DIR}/generated)
add_custom_target(gen_foo
  ${CMAKE_COMMAND} -E echo "void foo() {}" > ${CMAKE_BINARY_DIR}/generated/foo.c
  BYPRODUCTS ${CMAKE_BINARY_DIR}/generated/foo.c
)

foreach(_target ${APP_BUILD_TARGETS})
  target_sources(${_target} PRIVATE ${CMAKE_BINARY_DIR}/generated/foo.c)
endforeach()
```

Why `APP_BUILD_TARGETS` matters:

- A no-config app has one target.
- A config build has one target per config.
- Hardcoding `target_sources(<project> ...)` only covers the no-config case.

The app test `tests/generated_source_file` shows the post-registration pattern with a single target; `APP_BUILD_TARGETS` is the generic form you should use in reusable CMake.

## PCA

Enable Pre-Compilation Analysis for XC sources with:

```cmake
set(APP_PCA_ENABLE ON)
```

This enables XC whole-program analysis. Verified by `tests/pca_basic with spaces`, including correct handling of paths containing spaces.

## Output variables

`XMOS_REGISTER_APP()` exposes a few useful variables for follow-on CMake:

- `APP_BUILD_ARCH`: resolved architecture for the current build.
- `APP_BUILD_TARGETS`: list of configured application targets; use this for `target_sources()`, `add_dependencies()`, or other target-level edits after registration.

See [api-reference](api-reference.md) for the complete output-variable list.

## Build and run sequence

Standard application flow:

```console
cmake -G "Unix Makefiles" -B build
cd build
xmake
cd ..
xsim bin/<project>.xe
```

With configs, run the config-specific output instead:

```console
xsim bin/<config>/<project>_<config>.xe
```

The test harness in `tests/test_cmake.py` follows the same pattern: configure with CMake, build with `xmake`, then run each produced `.xe` with `xsim`.

## See also

- [api-reference](api-reference.md)
- [dependencies](dependencies.md)
- [static libraries](static-libraries.md)
- [`../assets/app_CMakeLists.txt`](../assets/app_CMakeLists.txt)
