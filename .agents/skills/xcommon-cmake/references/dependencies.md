# Dependencies, sandbox, and multi-app repos

Use this file when you need to fetch dependencies, choose dependency string formats, override dependency locations, or structure a repository that contains multiple applications. For app `CMakeLists.txt` patterns, see [applications](applications.md). For the full variable/option surface, see [api-reference](api-reference.md).

Start from these minimal templates for a multi-app repo:
- [`../assets/multiapp_root_CMakeLists.txt`](../assets/multiapp_root_CMakeLists.txt)
- [`../assets/multiapp_deps.cmake`](../assets/multiapp_deps.cmake)

## Sandbox structure

XCommon CMake assumes a **sandbox** root that holds application and library repositories as siblings.

- Applications usually live in `sw_*/app_*`.
- Modules and static libraries usually live in `lib_*`.
- Repositories are siblings at the sandbox root; do not nest app repos inside library repos or vice versa.
- Libraries use the usual double-nesting layout: repo root `lib_foo/`, then module content in `lib_foo/lib_foo/`.

Compact example:

```text
sandbox/
├── lib_i2c/
│   └── lib_i2c/
│       ├── api/
│       ├── src/
│       └── lib_build_info.cmake
├── lib_fft/
│   └── lib_fft/
│       ├── api/
│       ├── src/ or libsrc/
│       └── lib_build_info.cmake
└── sw_audio/
    ├── app_usb_audio/
    │   ├── src/
    │   └── CMakeLists.txt
    └── app_loopback/
        ├── src/
        └── CMakeLists.txt
```

When a dependency `lib_foo` is fetched into the sandbox, the clone root is typically:

```text
${XMOS_SANDBOX_DIR}/lib_foo
```

and the file XCommon CMake includes is typically:

```text
${XMOS_SANDBOX_DIR}/lib_foo/lib_foo/lib_build_info.cmake
```

## `XMOS_SANDBOX_DIR`

Set `XMOS_SANDBOX_DIR` before `XMOS_REGISTER_APP()` or `XMOS_REGISTER_STATIC_LIB()` when the project has dependencies.

Typical app pattern:

```cmake
set(XMOS_SANDBOX_DIR ${CMAKE_CURRENT_LIST_DIR}/../..)
```

Rules:

- Prefer a path relative to `${CMAKE_CURRENT_LIST_DIR}`.
- In the common `sw_*/app_*` layout, `../..` points at the sandbox root.
- `XMOS_SANDBOX_DIR` is only required when there are dependencies to resolve or fetch.
- If an app or static library has no dependencies, you can omit it.

## How dependency resolution works

Only list **direct** dependencies:

- Application direct deps go in `APP_DEPENDENT_MODULES`.
- Module direct deps go in `LIB_DEPENDENT_MODULES`.
- Static-library archive direct deps go in `LIB_ARCHIVE_DEPENDENT_MODULES`.

Do not flatten the whole dependency graph into the app. Each dependency declares its own sub-dependencies in its own `lib_build_info.cmake`.

Quote dependency entries because version suffixes use parentheses:

```cmake
set(APP_DEPENDENT_MODULES "lib_mod0(3.2.0)"
                          "lib_mod1(1.0.0)")
```

Traversal is depth-first. From the docs:

```cmake
# app CMakeLists.txt
set(APP_DEPENDENT_MODULES "lib_mod0" "lib_mod1")

# lib_mod0/lib_build_info.cmake
set(LIB_DEPENDENT_MODULES "lib_mod2")

# lib_mod1/lib_build_info.cmake
set(LIB_DEPENDENT_MODULES "lib_mod2" "lib_mod3")

# lib_mod2/lib_build_info.cmake
set(LIB_DEPENDENT_MODULES "lib_mod3")

# lib_mod3/lib_build_info.cmake
set(LIB_DEPENDENT_MODULES "")
```

Resolution order is:

```text
lib_mod0, lib_mod2, lib_mod3, lib_mod1
```

Important behavior:

- Missing dependencies are fetched the first time they are visited.
- If the same dependency appears again later in the tree, it is not fetched again.
- If a dependency is already present in the sandbox, XCommon CMake does not modify it.
- If you need a different version of a dependency that already exists locally, change it with normal `git` commands, then re-run `cmake`.

## Dependency string format

A dependency entry encodes two things:

1. where to clone from
2. what revision to check out

### Location forms

Supported location prefixes include:

- `lib_abc` — default host/org location
- `fork/lib_abc` — alternate GitHub owner/user
- `server:fork/lib_abc` — alternate host
- `https://server/fork/lib_abc` — explicit HTTPS URL

### Version forms

Supported suffixes include:

- no suffix -> `HEAD` (the default branch head)
- `(1.2.3)` -> tag `v1.2.3`
- `(v1.2.3)` -> tag `v1.2.3`
- `(develop)` -> branch `develop`
- `(4fa35fe)` -> commit `4fa35fe`

### Verified parsed examples

These are the exact parse results verified by the unit tests:

| Input string | Parsed repository | Parsed version |
| --- | --- | --- |
| `lib_abc` | `git@github.com:xmos/lib_abc` | `HEAD` |
| `lib_abc(1.23.456)` | `git@github.com:xmos/lib_abc` | `v1.23.456` |
| `lib_abc(v7.8.9)` | `git@github.com:xmos/lib_abc` | `v7.8.9` |
| `lib_abc(develop)` | `git@github.com:xmos/lib_abc` | `develop` |
| `fork/lib_012(0.0.1)` | `git@github.com:fork/lib_012` | `v0.0.1` |
| `github0.xmos.com:FORK/lib_.-a(333.444.555)` | `git@github0.xmos.com:FORK/lib_.-a` | `v333.444.555` |
| `othergitserver:fork/lib_ABC(branch-test)` | `https://othergitserver/fork/lib_ABC` | `branch-test` |
| `https://othergitserver/fork/lib_abc(TEST1)` | `https://othergitserver/fork/lib_abc` | `TEST1` |

Combined location + version examples:

```cmake
set(APP_DEPENDENT_MODULES "myuser/lib_abc(develop)"
                          "othergitserver.com:myuser/lib_foo(1.0.0)"
                          "https://othergitserver/myuser/lib_bar(4fa35fe)")
```

Practical notes:

- For the default GitHub-style forms, XCommon CMake checks whether SSH-key access is available and otherwise falls back to HTTPS.
- An explicit `https://...` dependency stays HTTPS.
- Numeric release versions are normalized to `vX.Y.Z`.
- A branch name or commit hash is used as given.

### Shallow clones

To shallow-clone missing dependencies during configure:

```console
cmake -G "Unix Makefiles" -B build -D DEPS_CLONE_SHALLOW=TRUE
```

This clones only a single commit for each missing dependency. It reduces clone size, but if you later need full history you must fetch it yourself.

## `XMOS_DEP_DIR_<module>` override

Default behavior is to resolve dependencies under `XMOS_SANDBOX_DIR`. Override that only for exceptional cases.

Pattern:

```cmake
set(XMOS_DEP_DIR_lib_i2c /path/to/lib_i2c)
```

The override points at the dependency repo root, not directly at `lib_build_info.cmake`. XCommon CMake still expects the nested layout under that root.

Verified example from `tests/dep_location`:

```cmake
set(APP_HW_TARGET XCORE-AI-EXPLORER)
set(APP_DEPENDENT_MODULES "lib_mod0" "lib_static0")

set(XMOS_SANDBOX_DIR ${CMAKE_SOURCE_DIR}/..)
set(XMOS_DEP_DIR_lib_mod0 ${CMAKE_SOURCE_DIR}/deps/lib_mod0)
set(XMOS_DEP_DIR_lib_static0 ${CMAKE_SOURCE_DIR}/deps/lib_static0)

XMOS_REGISTER_APP()
```

Implications:

- `lib_mod0` is resolved from `${CMAKE_SOURCE_DIR}/deps/lib_mod0/lib_mod0/...`.
- `lib_static0` is resolved from `${CMAKE_SOURCE_DIR}/deps/lib_static0/lib_static0/...`.
- Sub-dependencies of those libraries still resolve via `XMOS_SANDBOX_DIR` unless they also have their own `XMOS_DEP_DIR_<module>` override.

## Multi-app repository pattern

A multi-app repo is just a normal CMake project at the repo root that adds each app subdirectory.

Minimal root file: [`../assets/multiapp_root_CMakeLists.txt`](../assets/multiapp_root_CMakeLists.txt)

Minimal shared dependency file: [`../assets/multiapp_deps.cmake`](../assets/multiapp_deps.cmake)

Recommended shape:

```text
sandbox/
└── sw_multiapp/
    ├── CMakeLists.txt
    ├── deps.cmake
    ├── app_multiapp0/
    │   ├── CMakeLists.txt
    │   └── src/
    └── app_multiapp1/
        ├── CMakeLists.txt
        └── src/
```

Root `CMakeLists.txt`:

```cmake
cmake_minimum_required(VERSION 3.21)
include($ENV{XMOS_CMAKE_PATH}/xcommon.cmake)
project(sw_multiapp)

add_subdirectory(app_multiapp0)
add_subdirectory(app_multiapp1)
```

Shared `deps.cmake`:

```cmake
set(APP_DEPENDENT_MODULES "lib_mod0"
                          "lib_mod1"
                          "lib_mod2")
```

Each app then includes that shared file and sets its own app-local variables:

```cmake
cmake_minimum_required(VERSION 3.21)
include($ENV{XMOS_CMAKE_PATH}/xcommon.cmake)
project(multiapp0)

set(APP_HW_TARGET XCORE-AI-EXPLORER)
include(${CMAKE_CURRENT_LIST_DIR}/../deps.cmake)
set(XMOS_SANDBOX_DIR ${CMAKE_CURRENT_LIST_DIR}/../..)

XMOS_REGISTER_APP()
```

### Build all apps from the repo root

From `sw_multiapp/`:

```console
cmake -G "Unix Makefiles" -B build
cd build
xmake
```

Typical outputs:

- `app_multiapp0/bin/multiapp0.xe`
- `app_multiapp1/bin/multiapp1.xe`

If an app defines named configs, its outputs live under that app's config bin directory, for example:

- `app_foo/bin/conf0/foo_conf0.xe`
- `app_bar/bin/conf0/bar_conf0.xe`

### Build one app from its own directory

From `sw_multiapp/app_multiapp1/`:

```console
cmake -G "Unix Makefiles" -B build
cd build
xmake
```

Typical outputs:

- `bin/multiapp1.xe`
- or `bin/<config>/<project>_<config>.xe` when that app defines configs

### Best practice

In a multi-app repo, keep the **full union** of dependencies in one shared `deps.cmake` file.

Why:

- shared/common deps stay synchronized
- the repo can be configured either from the root or from a single app directory
- the generated manifest reflects the sandbox consistently

Do **not** redefine or trim `APP_DEPENDENT_MODULES` inside individual app `CMakeLists.txt` files after including the shared `deps.cmake`, or the manifest can become misleading.

## Sandbox manifest

Every configure generates:

```text
build/manifest.txt
```

Columns:

- `Name`
- `Location`
- `Branch/tag`
- `Changeset`
- `Depends_on` (shown only when `FULL_MANIFEST=TRUE`)

Rules verified in the implementation and unit tests:

- If a repo has no applicable git metadata, fields are shown as `-`.
- If both a branch and a tag describe the checked-out commit, the tag wins and is shown in `Branch/tag`.
- `Location` preserves the repository remote string.
- `Changeset` is the checked-out commit hash.
- `Depends_on` is a comma-separated dependency list and is hidden unless explicitly enabled.

To include the extra dependency column:

```console
cmake -G "Unix Makefiles" -B build -D FULL_MANIFEST=TRUE
```

Use the manifest when you need an exact record of what was actually built, especially when dependencies track branches instead of fixed tags.
