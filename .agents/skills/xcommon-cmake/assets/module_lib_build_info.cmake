set(LIB_NAME lib_<name>)
set(LIB_VERSION 1.0.0)
set(LIB_INCLUDES api)
# set(LIB_DEPENDENT_MODULES "lib_bar(1.2.3)")
set(LIB_DEPENDENT_MODULES "")
# set(LIB_OPTIONAL_HEADERS <name>_alt_conf.h)

XMOS_REGISTER_MODULE()
