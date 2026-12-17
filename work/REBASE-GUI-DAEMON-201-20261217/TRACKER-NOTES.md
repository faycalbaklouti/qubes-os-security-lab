# Tracker notes from REBASE-GUI-DAEMON-201-20261217 (17 Dec 2026)

Seen while rebasing QubesOS/qubes-gui-daemon#201 and kept out of it (C3.8 (c)). Both are on `main` cd07eadd and unchanged by #201; neither is a security issue or worth a PR on its own.

1. With ASan, GCC 14 warns `'strncpy' specified bound 64 equals destination size [-Wstringop-truncation]` for `strncpy(g->config_path, optarg, sizeof(g->config_path))` in `parse_cmdline_config_path()` (`gui-daemon/xside.c`, from eb5c544 of 2020). The next two lines terminate the string and exit when the path was cut, so it is a false positive. It breaks only a sanitizer build with the Makefile's `-Werror`; the shipped build has no warning.
2. LeakSanitizer reports 11 bytes allocated by `config_set_include_dir()` in `parse_config()` when qubes-guid exits early (for example "Domain 0 never runs a GUI agent"): the libconfig object isn't destroyed on that exit path. Memory freed by process exit; no impact.
