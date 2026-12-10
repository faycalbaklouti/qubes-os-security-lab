# Trace 49 Reproducer — Qubes Windows Tools Win64 (`mingw-w64`) + Wine 10.0 Pre/Post Harness

Source-only build and Wine 10.0 execution harness supporting [`40-MEDIUM-OPTIN`](../../advisories/02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md), [Trace 49](../../traces/49-wine10-win64-qwt-openurl-openinvm-pipe-and-gui.txt), and [`patches/verified/qwt-win64-upstream/`](../../patches/verified/qwt-win64-upstream/README.md).

Compiles the real Win64 PE binaries (`windows-utils.dll`, `open-url.exe`, `vm-file-editor.exe`, `qrexec-client-vm.exe`) and real-function Win64 test drivers (`qrexec-agent` `PipeClientThread`/`SetRequestUser`, `qubes-gui-agent-windows` `SendScreenGrants`/`SynthesizeKeycode`) with `x86_64-w64-mingw32-gcc` inside a Debian 13 (Trixie) container (`Containerfile`) and executes pre-fix vs post-fix cases under Wine 10.0 in throwaway Wine prefixes.

Caveats: Wine runs processes as a single Windows user and stubs `AssocIsDangerous()` to `FALSE`; no live Windows HVM or WDK kernel PV-driver build is run here.
