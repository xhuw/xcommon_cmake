# Static libraries

Use a static library repo when code is shipped as one or more prebuilt `.a` archives instead of being compiled entirely from source like a normal [module](modules.md).

If you need the source-library model instead, see [modules](modules.md).

A static-library repo has two separate modes:

1. **Build the archive(s)** from the static-library repo itself.
2. **Link the archive(s) into an application** that lists the repo as a dependency.

See the minimal templates in [`../assets/staticlib_lib_build_info.cmake`](../assets/staticlib_lib_build_info.cmake) and [`../assets/staticlib_CMakeLists.txt`](../assets/staticlib_CMakeLists.txt). For dependency string syntax and sandbox rules, see [dependencies](dependencies.md). For the full variable list, see [api-reference](api-reference.md).

## Layout

Typical repo layout:

```text
lib_x/
└── lib_x/
    ├── api/
    ├── src/              # optional extra sources compiled at app-build time
    ├── libsrc/           # sources used to build the .a archive(s)
    ├── CMakeLists.txt
    └── lib_build_info.cmake
```

`libsrc/` and `src/` are different:

- `libsrc/` feeds the archive build.
- `src/` feeds extra non-archive sources that are compiled into the consuming app.

## Mode 1: build the archive(s)

Build from the static-library directory itself (`lib_x/lib_x`).

### Required files

`CMakeLists.txt` is the entry point:

```cmake
cmake_minimum_required(VERSION 3.21)
include($ENV{XMOS_CMAKE_PATH}/xcommon.cmake)
project(lib_x)

set(XMOS_SANDBOX_DIR ${CMAKE_CURRENT_LIST_DIR}/../..)
include(lib_build_info.cmake)
```

`lib_build_info.cmake` defines the archive build and ends with `XMOS_REGISTER_STATIC_LIB()`.

### Core archive-build variables

Set variables before `XMOS_REGISTER_STATIC_LIB()`:

- `LIB_NAME`: repo/library name, e.g. `lib_x`.
- `LIB_VERSION`: `major.minor.patch`.
- `LIB_ARCHIVES`: optional list of named archives to build.
  - If unset, xcommon_cmake builds a single archive named after `LIB_NAME`.
- `LIB_ARCHIVE_ARCHS`: architectures for all archives unless overridden.
- `LIB_ARCHIVE_ARCHS_<archive>`: architectures for one named archive.
  - If neither this nor `LIB_ARCHIVE_ARCHS` is set, the default archive architecture is `xs3a`.
- `LIB_ARCHIVE_INCLUDES`: include directories used while compiling archive sources.
- `LIB_ARCHIVE_COMPILER_FLAGS`: compiler options for all archives.
- `LIB_ARCHIVE_COMPILER_FLAGS_<archive>`: extra/override flags for one named archive.
- `LIB_ARCHIVE_DEPENDENT_MODULES`: dependencies needed while building the archive.
  - Quote entries.
  - Set `""` if there are no dependencies.
- `XMOS_SANDBOX_DIR`: required only when `LIB_ARCHIVE_DEPENDENT_MODULES` is non-empty.

Archive source lists are optional. If you do not set them, xcommon_cmake recursively globs `libsrc/`:

- `LIB_ARCHIVE_XC_SRCS`
- `LIB_ARCHIVE_C_SRCS`
- `LIB_ARCHIVE_CXX_SRCS`
- `LIB_ARCHIVE_ASM_SRCS`

If you set these variables explicitly, paths are relative to the static-library directory.

### Minimal archive-build example

```cmake
set(LIB_NAME lib_x)
set(LIB_VERSION 1.2.3)
set(LIB_ARCHIVE_ARCHS xs2a xs3a)
set(LIB_ARCHIVE_INCLUDES api)
set(LIB_ARCHIVE_COMPILER_FLAGS -O3)
set(LIB_ARCHIVE_DEPENDENT_MODULES "")

XMOS_REGISTER_STATIC_LIB()
```

### Multiple named archives

Use `LIB_ARCHIVES` when one repo publishes multiple archive flavors, for example debug vs release:

```cmake
set(LIB_NAME lib_x)
set(LIB_VERSION 1.2.3)

set(LIB_ARCHIVES archive_dbg archive_rel)
set(LIB_ARCHIVE_ARCHS xs2a xs3a)
set(LIB_ARCHIVE_COMPILER_FLAGS_archive_dbg -g -O0)
set(LIB_ARCHIVE_COMPILER_FLAGS_archive_rel -O3)

set(LIB_ARCHIVE_INCLUDES api)
set(LIB_ARCHIVE_DEPENDENT_MODULES "lib_mod0(1.0.0)")

XMOS_REGISTER_STATIC_LIB()
```

### Unnamed/default archive behavior

If `LIB_ARCHIVES` is unset:

- one archive is built per selected architecture,
- the archive name is `LIB_NAME`,
- the default build arch is `xs3a` unless `LIB_ARCHIVE_ARCHS` or `LIB_ARCHIVE_ARCHS_<archive>` says otherwise.

This is the simplest form when the repo only ships one archive flavor.

### Output path

Built archives are written under `lib/<arch>/` in the static-library directory:

```text
lib/xs2a/lib_x.a
lib/xs3a/lib_x.a
```

For named archives, the archive filename matches the archive name rather than `LIB_NAME`.

### Build commands

From `lib_x/lib_x`:

```console
cmake -G "Unix Makefiles" -B build
cd build
xmake
```

## Mode 2: link archive(s) into an application

In app-build mode, the static-library repo is treated partly like a dependency repo and partly like a prebuilt archive provider.

### App-side variables

The application must list the repo in `APP_DEPENDENT_MODULES`:

```cmake
set(APP_DEPENDENT_MODULES "lib_x")
```

Archive selection is then controlled with:

- `APP_DEPENDENT_ARCHIVES`: archives linked into every app target.
- `APP_DEPENDENT_ARCHIVES_<config>`: archives linked only for one app config.

Each item can be either:

- the static-library name, if the repo exposes a single archive, or
- a specific archive name from `LIB_ARCHIVES`.

Examples:

```cmake
set(APP_DEPENDENT_MODULES "lib_x")
set(APP_DEPENDENT_ARCHIVES lib_x)
```

```cmake
set(APP_DEPENDENT_MODULES "lib_x")
set(APP_DEPENDENT_ARCHIVES archive_rel)
```

Per-config archive choice:

```cmake
set(APP_DEPENDENT_MODULES "lib_x" "lib_y")
set(APP_COMPILER_FLAGS_config0 -DAPP_MODE=0)
set(APP_COMPILER_FLAGS_config1 -DAPP_MODE=1)
set(APP_DEPENDENT_ARCHIVES_config0 archive_dbg lib_y)
set(APP_DEPENDENT_ARCHIVES_config1 archive_rel lib_y)
```

### Single-archive default behavior in apps

If the static-library repo exposes only one archive, the app does not have to set `APP_DEPENDENT_ARCHIVES`. xcommon_cmake can resolve the single archive automatically.

If the repo exposes multiple named archives, set `APP_DEPENDENT_ARCHIVES` or `APP_DEPENDENT_ARCHIVES_<config>` explicitly.

### Architecture selection in apps

xcommon_cmake links the archive from `lib/<APP_BUILD_ARCH>/`.

That means:

- build the archive for every architecture your consuming apps need,
- make sure `LIB_ARCHIVE_ARCHS` / `LIB_ARCHIVE_ARCHS_<archive>` includes those architectures,
- the app will pick the archive matching its target architecture.

## Additional source files in `src/`

A static-library repo can also ship extra non-archive source files in `src/`.

These are **not** compiled into the `.a`. Instead, when an app depends on the static-library repo, xcommon_cmake compiles them into the app like module sources.

Relevant variables are the normal `LIB_*` source/include variables:

- `LIB_XC_SRCS`
- `LIB_C_SRCS`
- `LIB_CXX_SRCS`
- `LIB_ASM_SRCS`
- `LIB_INCLUDES`
- `LIB_COMPILER_FLAGS`
- `LIB_COMPILER_FLAGS_<filename>`
- `LIB_DEPENDENT_MODULES`

Defaults:

- if the `LIB_*_SRCS` variables are unset, xcommon_cmake recursively globs `src/`,
- `LIB_INCLUDES` exports headers for this app-build mode,
- `LIB_COMPILER_FLAGS*` apply to these extra `src/` files, not to the prebuilt archive.

Important: **the archive is not rebuilt during application builds**. The app links the existing `.a` from `lib/<arch>/...` and separately compiles any extra `src/` files from the repo.

## Dependencies from a static-library repo

There are two dependency phases, so there are two dependency variables:

- `LIB_ARCHIVE_DEPENDENT_MODULES`: dependencies needed while building the archive from `libsrc/`.
- `LIB_DEPENDENT_MODULES`: dependencies needed when the repo is consumed by an app, typically for extra `src/` files or transitive static-library use.

Use the right one for the phase you are configuring.

Examples:

- archive build needs headers/sources from another [module](modules.md): set `LIB_ARCHIVE_DEPENDENT_MODULES`.
- app-build-time extra `src/` files need another module: set `LIB_DEPENDENT_MODULES`.
- one static library depends on another static library: you may need both variables if the archive build depends on it and consumers must also link it transitively.

Quote dependency entries, and set `""` when a dependency list is empty.

## Common patterns

### Simple single-archive repo

- omit `LIB_ARCHIVES`
- set `LIB_ARCHIVE_ARCHS xs2a xs3a` if you need both
- set `LIB_ARCHIVE_DEPENDENT_MODULES ""`
- app sets `APP_DEPENDENT_MODULES "lib_x"`
- app can usually omit `APP_DEPENDENT_ARCHIVES`

### Multiple archive flavors

- set `LIB_ARCHIVES archive_dbg archive_rel`
- use `LIB_ARCHIVE_COMPILER_FLAGS_<archive>` for flavor-specific flags
- app chooses the flavor with `APP_DEPENDENT_ARCHIVES` or `APP_DEPENDENT_ARCHIVES_<config>`

### Repo with archive plus extra app-build sources

- place archive sources in `libsrc/`
- place extra app-build sources in `src/`
- use `LIB_ARCHIVE_*` for archive build settings
- use `LIB_*` for extra source settings

## Agent checklist

When creating or editing a static-library repo:

1. Decide whether you are changing archive-build behavior, app-build behavior, or both.
2. Keep `libsrc/` and `src/` concerns separate.
3. If there is only one archive flavor, prefer the default `LIB_NAME` archive unless there is a reason to name multiple archives.
4. Ensure all required app architectures are present under `lib/<arch>/`.
5. Set all variables before `XMOS_REGISTER_STATIC_LIB()`.
6. If dependencies are non-empty, set `XMOS_SANDBOX_DIR` and quote dependency strings.
