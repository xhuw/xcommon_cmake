# Modules

A source **module** is a `lib_*` repository whose sources are compiled directly into the consuming application build. It is not an application entry point and it is not a prebuilt archive.

Use a module when you want to ship normal source code under `src/` and headers under `api/`, and let `XMOS_REGISTER_MODULE()` attach that code to every consuming app target.

For static archives (`.a` files), use [static libraries](static-libraries.md) instead.

## Layout

XCommon CMake expects the usual double-nested repository layout:

```text
lib_foo/
└── lib_foo/
    ├── api/
    ├── src/
    └── lib_build_info.cmake
```

A module does **not** have its own `CMakeLists.txt`, because it is never configured directly. It is loaded recursively when an application or another module declares it as a dependency.

## Minimal `lib_build_info.cmake`

Start from [`../assets/module_lib_build_info.cmake`](../assets/module_lib_build_info.cmake).

```cmake
set(LIB_NAME lib_foo)
set(LIB_VERSION 1.2.3)
set(LIB_INCLUDES api)
set(LIB_DEPENDENT_MODULES "")

XMOS_REGISTER_MODULE()
```

Rules:

- Set all `LIB_*` variables before `XMOS_REGISTER_MODULE()`.
- `LIB_NAME` must match the dependency name other repos use.
- `LIB_VERSION` is a 3-part version string.
- `LIB_DEPENDENT_MODULES` must be set to `""` when there are no deps.
- Quote `LIB_DEPENDENT_MODULES` entries, especially when they include `(version)`.

## Required variables

A source module needs these variables in `lib_build_info.cmake`:

- `LIB_NAME`: module name, usually `lib_foo`.
- `LIB_VERSION`: module version, e.g. `1.2.3`.
- `LIB_INCLUDES`: include directories exported by the module, relative to the module directory.
- `LIB_DEPENDENT_MODULES`: direct dependencies only. Use `""` if none.

Example with a direct dependency:

```cmake
set(LIB_NAME lib_mod1)
set(LIB_VERSION 1.0.0)
set(LIB_INCLUDES api)
set(LIB_DEPENDENT_MODULES "lib_mod2(2.5.1)")

XMOS_REGISTER_MODULE()
```

Only declare **direct** dependencies here. If `lib_mod1` uses `lib_mod2`, declare `lib_mod2` in `lib_mod1`; the application should not repeat that sub-dependency unless it uses it directly. See [dependencies](dependencies.md).

## Sources and defaults

By default, XCommon CMake recursively globs sources from `src/`:

- `*.xc`
- `*.c`
- `*.cpp`
- `*.S`
- `*.xscope`

Override the defaults with these variables, using paths relative to the module directory:

```cmake
set(LIB_XC_SRCS src/foo.xc)
set(LIB_C_SRCS src/foo.c)
set(LIB_CXX_SRCS src/foo.cpp)
set(LIB_ASM_SRCS src/foo.S)
set(LIB_XSCOPE_SRCS src/config.xscope)
```

Notes:

- If a variable is unset, XCommon CMake globs that language/config file type from `src/`.
- Set a variable to `""` to disable that class of files.
- `LIB_XSCOPE_SRCS` controls `.xscope` config files used by the module; they are discovered from `src/` by default like other source classes.

## Compiler flags

Use `LIB_COMPILER_FLAGS` for options that apply to most module sources:

```cmake
set(LIB_COMPILER_FLAGS -O3 -Wall -DMY_DEF=1)
```

Use file-specific flags when one basename needs different options:

```cmake
set(LIB_COMPILER_FLAGS_feature0.c -Os -DMY_FILE_DEF=1)
```

Important details:

- File-specific flags are keyed by **filename only**, not by path.
- They apply to every matching file with that basename inside the module.
- Use them for per-file `-D...` defines as well as normal compiler options.

## Optional headers

Modules can advertise headers that may or may not exist in the consuming app or another consuming module.
If the header is present in that consumer's include paths, XCommon CMake defines a macro of the form
`__<header-name-without-.h>_h_exists__` while compiling this module.

Declare explicit optional headers with `LIB_OPTIONAL_HEADERS`:

```cmake
set(LIB_OPTIONAL_HEADERS mod0_alt_conf.h)
```

There is also an **automatic** optional header name derived from `LIB_NAME` by stripping `lib_` and appending `_conf.h`:

- `lib_foo` -> automatic optional header `foo_conf.h`
- if `foo_conf.h` is present in the consuming include paths, XCommon CMake defines `__foo_conf_h_exists__`

Examples verified by the tests:

- `mod0_conf.h` -> `__mod0_conf_h_exists__`
- `mod0_alt_conf.h` -> `__mod0_alt_conf_h_exists__`

Typical pattern inside module code:

```c
#ifdef __foo_conf_h_exists__
#include "foo_conf.h"
#endif
```

That is commonly used for application- or product-specific constant overrides.

Consumer-side requirement: the optional header must be reachable through the consumer's include paths. For example, if an app stores `foo_conf.h` in its own `src/`, it should export that directory:

```cmake
set(APP_INCLUDES src)
```

A module can do the same with `LIB_INCLUDES` if it provides an optional header for one of its dependencies.

## Dependency behavior

`LIB_DEPENDENT_MODULES` uses the same dependency-string syntax as applications, including optional location and version selectors. Keep entries quoted:

```cmake
set(LIB_DEPENDENT_MODULES "lib_logging(3.1.1)"
                          "myuser/lib_xassert(develop)")
```

XCommon CMake resolves the dependency tree recursively. It also checks requested major-version compatibility against the loaded module's `LIB_VERSION` and warns on mismatch.

## When to use a module vs a static library

Use a module when:

- the implementation should be compiled from source into the app
- exported headers live under `api/`
- optional headers or per-file source options are part of the source integration story

Use a static library when the main deliverable is a prebuilt archive selected via `APP_DEPENDENT_ARCHIVES`; see [static libraries](static-libraries.md).

## Related references

- [dependencies](dependencies.md)
- [static libraries](static-libraries.md)
- [api-reference](api-reference.md)
