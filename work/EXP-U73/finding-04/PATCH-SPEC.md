# PATCH-SPEC: EXP-U73-04 (tracker-only non-security note)

1. `usr/libexec/desktop-config-dist/start-lxqt-session:92,102`: replace `--fixed-strings -- "^${check_config_line}\$"` with `--fixed-strings --line-regexp -- "${check_config_line}"`.
2. `usr/lib/python3/dist-packages/backlight_tool_dist/backlight_tool_dist.py`: port `PyQt5` imports and enum attributes to `PyQt6` to match `debian/control`.
3. `usr/lib/python3/dist-packages/livecheck/livecheck.py`: change line 898 to `re.compile(r"\\([0-7]{3})")` with `re.sub`, escape mount paths with `html.escape()` at lines 976-980, and print `arg` instead of `sys.argv[1]` at line 1221.
