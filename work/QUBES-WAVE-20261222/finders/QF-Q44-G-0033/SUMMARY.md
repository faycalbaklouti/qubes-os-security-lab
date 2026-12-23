# Audit Summary - Chunk Q44-G-0033

- **Chunk:** `Q44-G-0033` (`r44`, class `G`, `qubes-core-qrexec/lib/qubes-rpc-multiplexer:1-64`; identical to `r43`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Function counts:**
  - Total functions: 1
  - Clean: 1
  - Lead: 0
  - Unreachable: 0
  - Not-built: 0
- **Leads by confidence:**
  - High: 0
  - Medium: 0
  - Low: 0
- **Notes:** `qubes-core-qrexec` retired direct use of `qubes-rpc-multiplexer` in 4.3.2-1 (`libqrexec/exec.c:exec_qubes_rpc2`), while `qubes-core-admin/qubes/vm/adminvm.py:382` (`AdminVM.run_service`) still invokes it in dom0 and `qubes-vmm-xen-stubdom-linux/rootfs/gen:138` still installs it in the `-full` stubdom rootfs. All cross-boundary callers strictly sanitize service names and arguments upstream (no `/` or shell metacharacters), and all script expansions, option terminators, tests, environment resets, and `exec` handling in lines 1-64 are safe. Purely local/functional quirks (predictable `/tmp` FIFO paths with unchecked `mkfifo` when `XDG_RUNTIME_DIR` is unset, missing `/run/qubes-rpc` in default `QREXEC_SERVICE_PATH`, per-directory lookup order, and POSIX `exec` exiting 126/127 before lines 63-64) are recorded in `CHECKLIST.md` and `FINDINGS.md` as non-security notes.
