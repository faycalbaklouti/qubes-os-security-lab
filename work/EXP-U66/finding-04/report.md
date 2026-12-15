# OpenBSD agent 0.1.6.20: qvm-open-in-vm fails with doas permission error when run as root with a URL

Kind: bug, low (functional bug; tracker note only).

## What breaks

Running `qvm-open-in-vm <target> https://...` as `root` inside an OpenBSD drop 2 app qube fails with `doas: Operation not permitted` (`rc=1`), even though the same command works for files as `root` and works for URLs as `user`.

## Why it happens

In `openbsd/agent/qubes-vm-agent/overlay-0618/usr/local/bin/qvm-open-in-vm`, the file path (line 82) checks `if [ "$(id -u)" -eq 0 ]` and executes `/usr/local/bin/qrexec-client-vm` directly. The URL branch just above it (lines 78-80) omits that check and calls `"$DOAS" -n "$LX/qubes-user-openurl" "$target"` unconditionally:

```sh
if is_url "$filename" && [ ! -f "$filename" ]; then
    printf '%s\n' "$filename" | "$DOAS" -n "$LX/qubes-user-openurl" "$target" >/dev/null
    exit $?
fi
```

OpenBSD `doas` does not implicitly grant access to `root`, and `/etc/doas.conf` only permits `user`.

## Evidence

Live test on an OpenBSD drop 2 app qube (`logs/raw/C-live-full.log`):

```
$ qvm-run -p -u root openbsd-vm '/usr/local/bin/qvm-open-in-vm target-vm https://example.com/from-root'
doas: Operation not permitted
[rc=1]
$ qvm-run -p -u user openbsd-vm '/usr/local/bin/qvm-open-in-vm target-vm https://example.com/from-user'
[rc=0]
```

## Suggested fix

In the URL branch of `qvm-open-in-vm`, check `if [ "$(id -u)" -eq 0 ]` and invoke `/usr/local/bin/qrexec-client-vm -- "$target" qubes.OpenURL` directly, matching the file branch.

Models used: finding by Gemini 4 Neon, verification by Gemini 4 Neon, text by Gemini 4 Neon.

Written with AI assistance.
