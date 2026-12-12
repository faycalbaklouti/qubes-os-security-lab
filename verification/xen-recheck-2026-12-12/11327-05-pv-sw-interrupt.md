# Xen PV software interrupt emulation: fixed upstream as XSA-551

Status: fixed. Nothing to send.

Xen fixed this on 11 December 2026 as XSA-551 / CVE-2026-142568, commit
`2bd1a40c2a34` ("x86/pv: Always provide addr_size and policy for emulation").
Backports: 4.17 `bc331423ef`, 4.18 `f1e71090c5`, 4.19 `43da705865`, 4.20
`363053a414`, 4.21 `ae2d744193`, 4.22 `0de4c39a86`.

It covers our `11327-05` patch (published here on 3 December 2026):
`pv_emulate_sw_interrupt()` did not set `addr_size` and `cpu_policy` for the
instruction emulator. The upstream commit message also mentions "a separate
report against Xen 4.19" about the `BUG()` in ModRM handling, which is the
effect our patch described. That `BUG()` exists only up to 4.19.

The upstream fix is wider than ours. It also fixes `pv_emulate_gate_op()`,
`pv_emulate_privileged_op()` and `pv_ro_page_fault()`.

Credit: the advisory credits an automated scan run by AMD, later reported by
Anthropic's OSS-Scanner service. This audit does not claim the XSA.

Only PV guests are affected. Qubes OS runs no PV guests by default.
