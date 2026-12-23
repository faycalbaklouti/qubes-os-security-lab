# Audit Summary: Q43-D-0017

- **Chunk:** `Q43-D-0017` (`r43`, class `R43D`, `qubes-core-qrexec/daemon/qrexec-daemon.c:1-879`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Comparison with `r44`:** Lines `1-879` of `qubes-core-qrexec/daemon/qrexec-daemon.c` are byte-for-byte identical in `r43` and `r44`; all four leads apply equally to `r44`.

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** `23`
- **clean:** `18`
- **lead:** `5` (`handle_agent_hello`, `init`, `allocate_vchan_port`, `handle_cmdline_body_from_client`, `reap_children`)
- **unreachable:** `0`
- **not-built:** `0`

## Leads Grouped by Confidence (`FINDINGS.md`, 4 leads total)

### High Confidence (3)
1. **LEAD Q43-D-0017-01** (`qubes-core-qrexec/daemon/qrexec-daemon.c:668`, `handle_cmdline_body_from_client`): Cross-qube persistent DoS — a compromised peer qube that enlarges its own control vchan ring (>4 KiB) can send a ~4.5 KiB argument over an allowed service (`qubes.UpdatesProxy`, Whonix, GuiVM, or user-approved `ask` services), causing the target qube's `qrexec-daemon` to fail `libvchan_send()` on the target's 4096-byte ring and `exit(1)`, permanently unlinking the target's qrexec sockets until reboot. (Previously noted in internal third-pass `h01-qrexec-c` L1 only; `#11377`/`#261` covered only caller self-DoS and wrongly concluded cross-qube DoS was impossible on stock packages; unfixed in `r43`/`r44`.)
2. **LEAD Q43-D-0017-02** (`qubes-core-qrexec/daemon/qrexec-daemon.c:241`, `handle_agent_hello` and `init`): Startup timeout bypass — `QREXEC_STARTUP_TIMEOUT` ends once the guest publishes XenStore vchan nodes, leaving `handle_agent_hello()` (`libvchan_recv`/`libvchan_send`) and `init()`'s parent `poll()` loop completely unbounded. A compromised guest or stubdom can hang `qrexec-daemon` and `qubesd`'s `vm.start()` coroutine indefinitely while holding `vm.startup_lock`. (**New**, unfixed in `r43`/`r44`.)
3. **LEAD Q43-D-0017-03** (`qubes-core-qrexec/daemon/qrexec-daemon.c:611`, `handle_cmdline_body_from_client` and `reap_children`): Out-of-bounds read past `policy_pending[256]` into `.bss` on unmatched `MSG_SERVICE_CONNECT` (`:611`), signal-killed child slot leak (`:822-823`), and a **new** guest-triggerable race (`:839` + `main:1769-1775` + `qrexec_execute_vm` immediate `close`/`_exit(0)`) where `reap_children()` clears `policy_pending[i].pid = 0` before `MSG_SERVICE_CONNECT` is read, dropping valid VM-to-VM calls and making the `:611` OOB read reachable purely from an untrusted guest. (Items 1-2 open in `#11331`/`#11399`/`#256`; race trigger is new; unfixed in `r43`/`r44`.)

### Medium Confidence (1)
4. **LEAD Q43-D-0017-04** (`qubes-core-qrexec/daemon/qrexec-daemon.c:501`, `allocate_vchan_port`): Cross-qube vchan port table exhaustion — all peer qubes with `domid > target_domid` share 128 odd port slots with no per-source-domain quota, allowing one compromised peer with an allowed service (e.g., `qubes.UpdatesProxy`) to occupy all 128 slots and deny peer qrexec calls from all other qubes with `domid > target_domid`. (Briefly noted in internal `h01-qrexec-c` L10(d); unreported upstream and unfixed in `r43`/`r44`.)

### Low Confidence (0)
- None.
