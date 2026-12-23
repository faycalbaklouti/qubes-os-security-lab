No leads

Both functions in chunk `Q44-S-0026` (`qubes-core-agent-linux/config-overrides/profile.d_qt_x11_no_mitshm.sh:<script-main>` and `qubes-core-agent-linux/config-overrides/profile.d_qubes_disable_lesspipe.sh:<script-main>`) are 2-line static POSIX shell `/etc/profile.d/` scripts executing literal builtins (`export QT_X11_NO_MITSHM=1` and `unset LESSOPEN LESSCLOSE`) inside guest VMs with zero untrusted inputs.

Summary of clean bug-class sweeps:
- **a. C memory & integer safety:** No C code, memory allocation, or length arithmetic in this chunk.
- **b. Shared memory & double-fetch:** `QT_X11_NO_MITSHM=1` is a guest-local Qt workaround (not a Xen grant or GuiVM SHM boundary); neither script reads shared memory, QubesDB, or XenStore.
- **c. Path, filename & filesystem safety:** Neither script performs filesystem operations; both are installed root-owned at mode `0644` (`config-overrides/Makefile:9-10`).
- **d. Protocol framing & escaping:** Neither script parses, escapes, or formats any protocol or structured input.
- **e. Command & option injection:** Literal `export` and `unset` builtins only, with no variable expansion, globbing, command substitution, or external commands. `zqubes_disable_lesspipe.sh` sorts after Fedora's `less.sh` in default Qubes templates (`bash`/`dash`), and Debian templates do not enable `lesspipe` by default.
- **f. Policy, authorization & state machine:** No involvement in qrexec policy, `qubesd` authorization, or cross-domain state transitions.
- **g. Network & firewall:** No networking or firewall logic.
- **h. Error paths & resource exhaustion:** O(1) POSIX builtins with no FD/lock/grant allocations; profile loading in `libqrexec/exec.c:188-192` runs without `set -e`.
- **i. Historical QSB, r43 parity, and cross-repo check:** No matching QSB or tracker advisory in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`; both files are byte-identical to `r43` (`r43-delta.tsv:273-274`); `qubesidx.py` `callers`, `callees`, `similar`, and `query` found no cross-repo security variants.
