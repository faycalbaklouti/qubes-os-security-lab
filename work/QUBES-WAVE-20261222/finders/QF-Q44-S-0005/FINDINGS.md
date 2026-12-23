No leads

Every line of `qubes-core-qrexec/lib/qrexec-policy-agent-autostart` (lines 1–9, single function `<script-main>`, identical in `r43` and `r44`) was reviewed in source order and swept across all bug classes:

- **a. C memory & integer safety**: Clean (N/A) — 9-line POSIX shell script, no native code.
- **b. Shared memory & double-fetch**: Clean — no shared memory/vchan/Xen grants; the two `test -f` checks probe root-owned directories (`/var/run/qubes-service/guivm` and `/etc/qubes-release`) not writable by untrusted qubes or unprivileged users in dom0/GuiVM.
- **c. Path, filename & filesystem safety**: Clean — only two static absolute paths are tested, no temporary files or writes, packaged `0755 root:root` and launched from `0644 root:root` `/etc/xdg/autostart/qrexec-policy-agent.desktop`.
- **d. Protocol framing & escaping**: Clean — no protocol parsing or generation; `policy.Ask`/`policy.Notify` point directly to `/var/run/qubes/policy-agent.sock`, not to this script.
- **e. Command & option injection**: Clean — passes `sh -n`, `bash -n`, and `shellcheck -s sh`; no unquoted variables or globs; `"$@"` is double-quoted on line 9 and no arguments are passed by the `.desktop` caller; `PATH` lookup for `qrexec-policy-agent` occurs only within the local unprivileged dom0/GuiVM desktop session with no cross-boundary attacker control.
- **f. Policy, authorization & state machine**: Clean — POSIX boolean logic `! test -f /var/run/qubes-service/guivm && ! test -f /etc/qubes-release` correctly gates startup to GuiVM/dom0; `service.guivm` is dom0-controlled; forging either file inside a compromised AppVM is purely intra-VM because dom0 only contacts the configured `guivm`.
- **g. Network & firewall**: Clean (N/A) — no networking or firewall interaction.
- **h. Error paths & resource exhaustion**: Clean — non-GuiVM/non-dom0 exits `0` immediately; `exec` replaces the shell without looping or holding resources; not triggerable across trust boundaries.
- **i. Historical QSB & duplicate check**: Clean — no prior QSBs, advisories, or open/closed submissions target `lib/qrexec-policy-agent-autostart`, and no sibling variants with cross-boundary defects were found in this chunk.
