/* Stand-in for the wlroots logging header: messages are dropped. */
#ifndef SHIM_WLR_UTIL_LOG_H
#define SHIM_WLR_UTIL_LOG_H
#include <inttypes.h>

enum wlr_log_importance { WLR_SILENT, WLR_ERROR, WLR_INFO, WLR_DEBUG };

#define wlr_log(verbosity, fmt, ...) ((void)(verbosity))

#endif
