# EXP-U55: Xen MSI-X: the descriptor freed without RCU and the stale table entry, driven by an HVM qube that owns a device

| Field | Value |
|---|---|
| Rank | 1 |
| Coverage table rows | 3 |
| Finder model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Verifier model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Hosts | aws3 or aws4 (nested Xen 4.19.6-7 debug and release builds with emulated VT-d, rebuilt from `EXP-U39-ver/logs/lab/`), aws2 (builds), perf3bm or perf2bm for one unassisted bare-metal run only if a spare MSI-X function exists |
| Effort | 8 to 10 hours |
| Depends on | nothing |
| Can run in parallel with | EXP-U56, EXP-U58, EXP-U60; its bare-metal step must not overlap EXP-U57 on the same host |

## Why it matters

In a default install, sys-net and sys-usb are HVM qubes that own real PCI devices, a network card and a USB controller, and most of those devices use MSI-X. The Qubes threat model expects a net or USB qube to be compromised. The boundary that has to hold is guest to Xen.

EXP-U39 (14 Dec) read Xen's MSI, MSI-X and IOMMU code line by line and found 11 bugs. Its verifier dropped every security tag: ten need a compromised stub domain and end in a host crash, or showed no effect on other qubes. The verifier singled out one item: EXP-U39-08. `msi_free_irq()` unlinks and frees a `struct msi_desc` without RCU (`xen/arch/x86/msi.c:564-565` as EXP-U39-ver cites it), while the HVM MSI-X handlers walk `pdev->msi_list` under `msixtbl_rcu_lock` only (`xen/arch/x86/hvm/vmsi.c:216`). An HVM qube that owns an MSI-X device can drive both sides by itself: one vCPU toggles MSI-X so that its device model unmaps the interrupt, another reads the MSI-X table. No stub-domain compromise is needed. Stock Xen survived 15,000 stub-domain map and unmap cycles and 2,900 guest-driven toggles in a nested lab, so the claim bar is not met. EXP-U39-ver: "Of the 11 findings, this is the only one that deserves more work. A run with a widened race window would show whether a crash follows, and anything beyond a crash would need evidence of memory reuse."

EXP-U39-09 is the second open item. `deassign_device()` leaves a stale `msixtbl_entry` that `msixtbl_find_entry()` doesn't check against the current owner. The finder's two-guest run never created the second guest ("invalid domain identifier"), so whether the device's next owner hits the old entry was never shown. Moving a device between qubes is ordinary: a NIC given to another net qube, a USB controller after a sys-usb restart.

## Already covered (read first, don't repeat)

- `R/EXP-U39/finding-08/` (report, `poc/h3full-stock-dbg.log`, `h3full-stock-rel.log`, `h3b-stock-dbg.log` and the patched runs) and `R/EXP-U39/finding-09/` (`poc/c10v2-stock-dbg.log`).
- `R/EXP-U39-ver/SUMMARY.md`, `tracker-notes.md`, `logs/verifier/` (staging re-check at `8deb1ca947a0`, finder log extracts) and `logs/lab/` (the scripts that build Xen 4.19.6-7 debug and release with a baked dom0 image and XTF probes).
- H3-xen-boundary (12 Dec): patch `04-msix-desc-rcu`, verified end to end on nested VT-d by EXP-U39 (`R/EXP-U39/proof-for-publish/xenproject__xen__h3-msix-desc-rcu-nested-vtd/`).
- EXP-U18 (live PCI attach and detach on emulated VT-d) and EXP-U41 (VF MSI-X and per-VF IOMMU context).

## Scope

1. Xen 4.19.6-7 as shipped (`xen-hypervisor-4.19.6-7.fc41`; `QubesOS/qubes-vmm-xen` `release4.3` `9a0e6ec3`) and upstream `staging` (fetch again; `8deb1ca947a0` on 14 Dec): `xen/arch/x86/msi.c` (`msi_free_irq`, `__pci_disable_msix`, `msix_capability_init`), `xen/arch/x86/hvm/vmsi.c` (`msixtbl_addr_to_desc`, `msixtbl_find_entry`, `msixtbl_read`, `msixtbl_write`, `msixtbl_pt_register`, `msixtbl_pt_unregister`), `xen/drivers/passthrough/pci.c` (`deassign_device`), and the unmap paths in `xen/arch/x86/irq.c`.
2. The path from a guest's config-space write to `PHYSDEVOP_unmap_pirq` and `XEN_DOMCTL_unbind_pt_irq` in the stubdomain's QEMU 9.0.2 (`hw/xen/xen_pt_msi.c` with the Qubes patches in `qubes-vmm-xen-stubdom-linux` `release4.3` `45b6b868`).
3. The same functions in Xen 4.22.0 (R4.4), for the result table.

## Method

1. Write down the guest-only sequence on R4.3.2: which config-space writes make the stubdomain's QEMU unmap and unbind the interrupt, and which MMIO accesses enter `msixtbl_read` or `msixtbl_write` at the same time. Confirm it with a trace in the nested lab (`xl dmesg` with `iommu=debug`, the stubdomain console).
2. Assisted arm, labelled as such: a debug Xen with a short delay injected between `list_del()` and `xfree()` in `msi_free_irq()` (test-only patch). Run the guest-only sequence from a throwaway HVM with an emulated MSI-X device (`e1000e` or `igb`) under emulated VT-d. Record whether the reader touches the freed descriptor (list poison, `ASSERT`, page fault, or a read of a poisoned field). Then the same with the H3 fix, then with the fix reverted.
3. Unassisted arm: stock release and debug builds, the same guest-only sequence, a fixed time budget, in the nested lab. If a spare MSI-X function exists on perf3bm or perf2bm (check `lspci` and `qvm-pci` under `/root/e2e/LOCK`; never take dom0's own NIC or USB controller), repeat on bare metal with KSM off. A race result from a KSM-on nested host is not evidence that the race can't be hit.
4. EXP-U39-09: assign the device to throwaway HVM A, enable MSI-X, deassign it, assign it to HVM B. Check from B's side and with `xl debug-keys M` and `Q` whether B's MSI-X table accesses resolve through A's stale entry. Three arms with EXP-U39's fix for 09.
5. Normal use with each fix: passthrough networking with MSI-X, repeated assign and deassign, a sys-net restart.

## Expected proof

For 08: the assisted arm's three logs (stock, fixed, reverted) and the unassisted runs with their time budget, each with boot_id and KSM state. A security claim needs an effect on stock Xen, or clear evidence that freed memory is read after reuse. A host crash caused by a guest is DoS, which our rules count as non-security unless it reaches another qube's data. For 09: the two-guest run in three arms.

If either item meets the bar: a proof folder `proof-for-publish/xenproject__xen__msix-desc-lifetime/` and a plain bug-report text for xen-devel with the four security grounds first. Xen takes bug reports from us, not patches (Stefano Stabellini on xen-devel, 15 Dec). Otherwise tracker notes.

## Recommended models

Finder Gemini 4 Neon, verifier Claude Opus 5.5. Gemini ran EXP-U39 and wrote the lab scripts this lane extends. Opus did EXP-U39-ver's source re-check and knows where the finder's runs fell short. Anthropic models declined turns on hypervisor race work in round 3 (EXP-U39-ver, EXP-U31), and a declined Opus turn falls back to Gemini, which would put both sides on one family. With Gemini as the finder, a fallback in the finder lane stays in its own family. If the verifier's transcript shows Gemini answering its turns, those parts need another Anthropic pass.

## Standard lane rules

- Read the standing rules before starting: `/srv/lanes/AGENTS.md` and `/root/.omo/agent/AGENTS.md` (both in every lane's context on aws2), and the lane rules `/srv/lanes/rules/{BRIEF,EXP-RULES,PROOF-RULES,CLARITY-RULES,REVIEW-RULES}.md` on aws2 (copies under `R/` on aws, where R = `/srv/qubes-lab/runs/completion-20261212`).
- Defensive audit under the Qubes OS threat model only; no weaponized PoC. A security finding names a realistic attacker and what they control, the boundary crossed, the affected setup (default or opt-in) and a demonstrated confidentiality, integrity or isolation break. DoS-only results are non-security under our rules. Frame reliability, functional and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness with ASan or UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, the KSM state (`KSM on at L0` for nested labs, `KSM off` on perf2bm and perf3bm) and exact package versions or commit SHAs in every log. Anything a fix changes is shown in three arms: stock, fixed, reverted.
- Check for duplicates before writing anything up: `/srv/qubes-lab/tracker/docs/submissions.md`, the tracker's `advisories/`, `proofs/` and `docs/`, the JUDGE-QUEUE `items`, `claimed`, `done` and `held` dirs, `R/GITHUB-SNAPSHOT/INDEX.json`, and the upstream tracker (anonymous API, a few calls only). If ours or anyone's open item covers it, write `duplicate of <link>` in SUMMARY.md and stop that item.
- Non-security findings get tracker notes only (user decision, 14 Dec). Queue judge items only for verified security fixes and for replies we owe a maintainer. Every security item starts with its four grounds: who the attacker is and what they control, which boundary they cross, the precondition, and what was shown.
- Writing: load the skills qubes-code-quality, qubes-description-quality and clear-human-communication before the first read of a repository and before writing any note or proof README, and write `skills loaded: <names> <UTC time>` in the lane notes (again after any context compaction). Run `~/.omo/agent/skills/qubes-description-quality/tools/style-check` (`--kind issue` on proof READMEs and tracker notes, `--kind shape --git <checkout>` on any branch) and answer every WARN in SUMMARY.md.
- Models: a Gemini session may analyse, verify and write harnesses and internal notes, never submitted code or prose and never user-facing docs such as proof READMEs. Submitted patches are Claude Fable 5.2's (unavailable at the moment): leave a `PATCH-SPEC.md` for the writer and keep going; only write STATUS `blocked: needs a Fable/Opus writer: <what>` if the lane cannot finish without it. In SUMMARY.md, list each step with the model that did it, measured from your transcript, refusal-fallback turns included. A verifier counts as independent only if its family did none of the work it checks, by the transcripts.
- Never post, push, comment, mail, edit the tracker, start subagents or post on Matrix. Don't touch `amd2`, the instance `<aws-instance-id>` or `~/vultr`.
- Hosts: builds and source work on aws2; fuzzing campaigns and large builds on aws3 or aws4. Before booting a private nested lab or starting a CPU-heavy job there, run `ssh <host> sh /srv/e2e/scripts/lab-capacity.sh <GB>` and go ahead only on `CAPACITY OK` (on `CAPACITY WAIT`, try the other host, a standing lab, or bare metal when no network is needed; re-check every 10 minutes from a monitor). On shared hosts (perf2bm, perf3bm, the standing labs) use throwaway qubes named `e2e-exp-u55-*`, take `flock /root/e2e/LOCK` for any dom0 package or boot change, log it in `/root/e2e/SWAP.log` and leave `rpm -V` clean before releasing the lock; take `/root/e2e/LOCK.display` for tests on a bare-metal display. qrexec policy file names are lowercase. Never restart qubesd while another lane creates a qube. Remove every VM, qube, lab and scratch clone you created before you stop.
- Lane dir on aws: `R/EXP-U55/` with `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}` and, for anything to be published, `proof-for-publish/<owner__repo__topic>/` (its README written by a Claude model). Print `WORKING: EXP-U55 - <phase>` before long passes. Write the one-line `STATUS` (`done` or `blocked: <reason>`) last.
