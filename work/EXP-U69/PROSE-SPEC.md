# PROSE-SPEC for EXP-U69 (for Claude prose writer)

Because this finder lane ran on Gemini 4 Neon, no user-facing tracker document, proof README, or upstream mail text was drafted here. Once `EXP-U69-ver` (Claude Opus 5.5) independently verifies the findings and any dynamic confirmation is completed, a Claude Fable 5.1 / Opus 5.5 writer should draft:

1. **For `EXP-U69-01` (`xen-netback` `xenvif_skb_zerocopy_complete` UAF) and `EXP-U69-02` (`xen-pciback` `op_work` vs detach/release UAF):**
   - Route per 17 Dec 2026 user decision: bug reports (no patch attached) to `security@xenproject.org` alone, stating plainly that there is no embargo and that the finding and tracker are public.
   - Open with the four security grounds in plain English:
     - `EXP-U69-01`: any unprivileged guest controlling TX zerocopy packets and its XenStore vif `state` node -> NetVM kernel (`sys-firewall`, `sys-net`, `sys-whonix`) -> default Qubes OS 4.3.2 / R4.4 (`CONFIG_PREEMPT=y`, `CONFIG_PREEMPT_RCU=y`, `CONFIG_PANIC_ON_OOPS=y`) -> state exact evidence tier (currently source analysis; update only after live/verifier confirmation).
     - `EXP-U69-02`: compromised HVM stubdomain (`sys-net-dm`, `sys-usb-dm`) or PV PCI guest controlling `sh_info` PCI ops and `XenbusStateReconfiguring` timing -> `dom0` kernel (`xen-pciback`) -> PCI hot-unplug (`qvm-pci detach`) or dom0 `unbind` -> state exact evidence tier.
   - Include exact file paths, function names, line numbers on `v6.18.68` and `v7.3.9`, conceptual root cause, and fix description in words (no patch diff for Xen lists).
   - End with one-sentence AI disclosure and model attribution covering finder (`ai-gateway/gemini/gemini-4-neon:xhigh`), verifier (`EXP-U69-ver`), and prose/patch writer models.

2. **For `EXP-U69-03` through `EXP-U69-08`:**
   - Tracker-only notes (non-default `xen-scsiback` for `03`; non-security `[bug:low]` for `04`–`08`; coordinate `06` with `EXP-U70`).
   - Run `~/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue` (or `--kind mail` for mail) on every final text before queueing.

Superseded on 17 Dec by the resume on Claude Opus 5.5: the tracker notes, proof README and planned mail it asks for were written then (see SUMMARY.md).
