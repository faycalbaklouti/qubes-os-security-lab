# PROSE-SPEC for EXP-U71-F02 (for Claude writer lane)

Target route (per 17 Dec user decision): `security@xenproject.org` alone (no Cc), stating near the top that there is no embargo and that the finding, proof, and tracker are public, with the public proof URL. No attached or inline patch (per 15 Dec Xen DCO steer).

## Verified facts to include

- **Summary (lead, no code names in sentence 1):** When FRED event delivery is active, Xen silently skips every PV speculation mitigation and XPTI on PV guest entry and exit, even while reporting them enabled at boot, and disables context-switch IBPB when entry IBPB is configured.
- **Four security grounds (opening paragraph):** An unprivileged 64-bit PV guest (and, on Intel FRED, an HVM guest interrupted by an early-VMExit NMI or `#MC`) runs without the configured microarchitectural or XPTI isolation barriers against Xen and other domains. Precondition: a FRED-capable CPU running Xen 4.22.0+ (FRED is on by default and declared fully supported on AMD Zen 6+; opt-in `fred=1` on Intel Panther Lake / Diamond Rapids) with any PV domain and either explicit PV mitigations (`spec-ctrl=ibpb-entry`, `verw=pv`, `rsb=pv`, `xpti=1`), future AMD `VERW_CLEAR` microcode, or default Intel PV/HVM mitigations (`MSR_SPEC_CTRL`, `VERW`, `SCF_ist_sc_msr`, `SCF_ist_rsb`). Shown by source inspection, `objdump -d` of compiled stock `RELEASE-4.22.0` and `staging` `bc0508cfb9`, and live emulated-FRED Bochs boots showing `IBPB-ctxt` disabled while `IBPB-entry`, `MSR_SPEC_CTRL`, `RSB`, `VERW`, and `XPTI` are logged as enabled.
- **Exact mechanism (pointers):**
  - `xen/arch/x86/x86_64/entry.S:184` (`restore_all_guest`) jumps to `eretu_exit_to_guest` ahead of `VCPUMSR_spec_ctrl_raw`, XPTI `pv_cr3`, `SPEC_CTRL_EXIT_TO_PV`, and `SPEC_CTRL_COND_VERW`.
  - `xen/arch/x86/x86_64/entry-fred.S` (`entry_FRED_R3`, `eretu_exit_to_guest`, `entry_FRED_R0`) has no `SPEC_CTRL_*` macros and no XPTI CR3 switches.
  - `xen/arch/x86/spec_ctrl.c:1138` sets `opt_ibpb_ctxt_switch = 0` whenever `opt_ibpb_entry_hvm && opt_ibpb_entry_pv`, leaving PV guests with zero IBPB on both entry and context switch.
  - `xen/arch/x86/pv/emulate.c:123` (`pv_set_reg`) writes `MSR_SPEC_CTRL` only to `msrs->spec_ctrl.raw`, expecting `SPEC_CTRL_EXIT_TO_PV` to load it into hardware.
- **Affected versions:** Xen 4.21.1+, 4.22.0, 4.22.1, `stable-4.22` (`59e7e39179`), `staging` (`bc0508cfb9`). Workaround: `fred=0`.
- **Untested scope:** Not run on physical AMD Zen 6 or Intel Panther Lake hardware; verified statically, by binary disassembly, and on Bochs `wildcat_lake` emulated FRED.
- **Disclosure & models:** Fill from `EXP-U71` (Gemini 4 Neon), `EXP-U71-ver` (Claude Opus 5.5), and writer/council models.
