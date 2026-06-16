set(LIB_NAME lib_x)
set(LIB_VERSION 1.2.3)

# Build one archive per arch; add LIB_ARCHIVES for named variants.
set(LIB_ARCHIVE_ARCHS xs2a xs3a)
set(LIB_ARCHIVE_INCLUDES api)
set(LIB_ARCHIVE_COMPILER_FLAGS -O3)
set(LIB_ARCHIVE_DEPENDENT_MODULES "")

# Export headers / extra src settings here when app-build mode needs them.
set(LIB_INCLUDES api)

XMOS_REGISTER_STATIC_LIB()
