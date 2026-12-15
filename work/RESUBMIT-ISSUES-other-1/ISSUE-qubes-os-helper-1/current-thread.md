# Live thread as read from the GitHub snapshot (taken 2026-12-15T13:08Z)

URL: https://github.com/Gizooyx/qubes-os-helper/issues/1
Title: Untrusted qube can write arbitrary files to dom0 (~ or /srv/salt) and spoof Salt formula names (_grains) [sec:high]
State: OPEN
Linked items: [{"source":{"url":"https://github.com/Gizooyx/qubes-os-helper/pull/2","state":"OPEN"}}]

## Current body (verbatim)

Fetching a file or Salt formula from an untrusted qube into `dom0` lets the qube write arbitrary files into `~` (such as `~/.bashrc` or autostart entries) or as `root` under `/srv/salt`:

1. `tar xzf` extracts all members returned by the untrusted qube instead of only the requested path, and under `use_sudo=True` preserves `04755` setuid-root bits and device nodes.
2. The symlink check pipeline can be bypassed when trailing tar entries break the pipe early (`20/20` runs), and denylisting only symlinks still permits hardlinks (`^h`), devices (`^b`/`^c`), and FIFOs (`^p`).
3. GNU `tar` defaults to `--unquote`, so `\056` decodes to `.` and extracts `./top.sls`.
4. `detect_formulas()` accepts arbitrary stdout lines from the untrusted qube, allowing `_grains`, `_modules`, or `top.sls` to be copied into `/srv/salt` (executed as `dom0` root even under `test=True`).

Tested with `pytest` and a fake `qvm-run` (`119/119` upstream tests + `22/22` security tests pass with a +8/-4 line patch). The fix is #2, which also shows the FIFO, hardlink and formula-name cases before and after on a live Qubes OS 4.3.2 `dom0`.

Written with AI assistance.


## Comments

(none)
