# Trace 49 reproducer: Qubes Windows Tools built for Win64 with `mingw-w64` and run under Wine 10.0

The harness builds parts of Qubes Windows Tools from source and runs each test before and after the fix. It backs advisory [`40-MEDIUM-OPTIN`](../../advisories/02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md), [Trace 49](../../traces/49-wine10-win64-qwt-openurl-openinvm-pipe-and-gui.txt) and the patches in [`patches/verified/qwt-win64-upstream/`](../../patches/verified/qwt-win64-upstream/README.md).

It compiles Win64 PE binaries and test drivers for the listed functions with `x86_64-w64-mingw32-gcc`, inside a Debian 13 (Trixie) container built from `Containerfile`:

| Built | Names |
|---|---|
| Binaries | `windows-utils.dll`, `open-url.exe`, `vm-file-editor.exe`, `qrexec-client-vm.exe` |
| `qrexec-agent` functions | `PipeClientThread`, `SetRequestUser` |
| `qubes-gui-agent-windows` functions | `SendScreenGrants`, `SynthesizeKeycode` |

Each test run uses its own throwaway Wine prefix. `run-all.sh` builds and runs both versions in the container and writes its logs to `logs/`.

## Limits

Wine runs all processes as one Windows user and stubs `AssocIsDangerous()` to return `FALSE`. The harness neither runs on a live Windows HVM nor builds kernel PV drivers with the WDK.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
