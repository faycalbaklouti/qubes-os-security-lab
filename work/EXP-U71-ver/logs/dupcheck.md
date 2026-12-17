# Duplicate and known-issue checks (17 Dec 2026, 02:40Z to 03:40Z)

| Where | Query | Result |
|---|---|---|
| tracker `docs/submissions.md` (aws, commit eb0c11343e85, refreshed 01:03Z) | `fred`, `sysenter`, `ibpb`, `spec.ctrl` | no match |
| JUDGE-QUEUE items, claimed, done, held, held-archive, held-released, prejudge, verdicts | `fred`, `sysenter` | only `EXP-U56-F01-WRITER-A2` (stale FRED event data on a faulting ERETU: a different bug) |
| tracker advisories, proofs, docs, verification, audit | `FRED`, `eretu`, `entry_FRED` | only the EXP-U56-F01 material (advisory 79, `proofs/xen__x86-fred-eretu-event-leak/`) and the 4.22 source-review scope files |
| earlier lanes under `runs/completion-20261212` | `FRED` in `*.md`/`*.json` | EXP-U56 family only (same different bug) |
| xen-devel thread indexes, 2025-08 to 2026-12 (`lists.xenproject.org/archives/html/xen-devel/<month>/threads.html`) | subjects with `fred`, `sysenter`, `eretu`; separately `spec-ctrl`, `ibpb` for 2026-06 to 2026-12 | FRED series v1 to v4, SYSCALL compatibility, kexec, NMI EVENT_CHECK, AMD default, CI on the PTL runner, triple-fault reboot, BSP rsp0; spec-ctrl threads are the ASI series, nested SVM SpecCtrl and DO_COND_BHB_SEQ. None about FRED and the PV speculation actions, or SYSENTER and IF |
| XSA list (`xenbits.xen.org/xsa/xsa.json`, 550 entries, newest XSA-552) | titles with FRED, SYSENTER, ERETU, IBPB, speculative | no FRED entry; precedents only (XSA-44, XSA-339 SYSENTER DoS; XSA-479 incomplete IBPB for vCPU isolation) |
| Xen GitLab issues | `FRED`, `SYSENTER`, `ibpb` | `#148` Prototype x86 FRED support (2023, no gap list), `#133` x86/spec-ctrl IBPB improvements, `#153` series roll-up, `#62` closed; none covers either finding |
| xen.git staging and stable-4.22 / stable-4.21 history | `git log --grep=fred` | no fix of either finding; staging HEAD still `bc0508cfb96d` |
| qubes-issues (GitHub search) | `FRED`, `SYSENTER` | `#11300`, `#2442`: unrelated |
| qubes-issues | `cpufreq`, `xenpm`, `HWP` | `#10350` (Ivy Bridge P-state regression, open, affects-4.3) matches N01; `#4604` older, related symptom; `#11369` ours, about other mitigations |
| QubesOS/qubes-vmm-xen PRs | `#226` | ours, open, same leak as D01 |
