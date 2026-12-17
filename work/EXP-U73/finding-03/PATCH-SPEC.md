# PATCH-SPEC: EXP-U73-03 (tracker-only non-security note, for future Claude writer if upstreamed)

1. Remove the shared world-writable `/run/backlight-tool-dist` IPC file altogether (pass the brightness value over stdin via `privleap` `StreamStdin=true` once supported, or use per-UID `0700` directories / `0750 root:privleap` with `O_NOFOLLOW` and `test ! -L` checks in `backlight-tool-dist-handler`).
2. At minimum, change `usr/lib/tmpfiles.d/desktop-config-dist.conf` to `1777` (or better, eliminate world-writability) and verify `[ ! -L "$bl_pct_file" ]` and `O_NOFOLLOW` in `backlight-tool-dist-handler` and `backlight-tool-dist-agent`, without echoing raw root-read file contents to stderr.
