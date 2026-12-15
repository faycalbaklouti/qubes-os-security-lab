# EXP-U16: Qubes downstream patches in qubes-vmm-xen, qubes-vmm-xen-stubdom-linux and qubes-linux-kernel

Status: done, 13 Dec 2026, 00:00 UTC. Every downstream patch, config file, spec and stubdom script on both branches of the three repositories was read at the current upstream heads: 296 files, each listed with its sha256 and verdict in `covered-clean.md`. The review found two new defects, both `tracker-only`, so nothing is queued for posting. Defects it found in six other patches were already in the tracker and are not refiled (`evidence/duplicate-checks.txt`); three of them (the two `xl console` escape-filter bypasses and the console-log growth) were re-confirmed live on bare-metal R4.3.2.

## New findings, ranked

| # | Severity | What | Boundary | Default or opt-in | Evidence tier | PoC result | Upstream |
|---|---|---|---|---|---|---|---|
| [finding-01](finding-01/report.md) | medium (unreleased branch) | `qubes-vmm-xen` `main`: the R4.4 development builds (`rdevel` `xen-4.22.0-1.18`) miss the XSA-524, 525, 535 and 543 fixes that R4.3 ships; Qubes rates all four "affected" (QSB-123/125/126) | guest -> Xen, per the advisories | opt-in: R4.4 dev packages; R4.3 not affected | shipped SRPM source + hypervisor build | before: 4 of 4 NOT FIXED; after adding 8 patch files: 4 of 4 FIXED, builds OK before and after (2 warnings each) | tracker-only: R4.4 unreleased, QSBs list R4.3 only, maintainers asked for no XSA-pull PRs on `main` (#229/#230) |
| [finding-02](finding-02/report.md) | low | `qubes-vmm-xen` `release4.3` 0301/0302 sub-page r/o MMIO backport: on AMD the HVM qube that owns a shared XHCI debug controller is crashed (`domain_crash()`) on writes to the DbC page | none (reliability) | opt-in debug: AMD + `dbgp=xhci,share=yes` + controller in an HVM qube | shipped source, line-cited, plus upstream fix `8f36bde2b2a1` describing the same failure | not reproduced: no AMD host with an XHCI debug controller; QEMU's xHCI has no debug capability | tracker-only, addendum to tracker C-01; fixed upstream in 4.21, so `main` (4.22) is fine |

## Found again, already in the tracker (not refiled)

| Patch | Defect | Tracker item | Added by this lane |
|---|---|---|---|
| 1009 (xenconsole ESC filter) | `xl console -e` falls through into `-r` and turns the filter off; UTF-8 C1 controls (`C2 9B`) pass the filter | C-04; 08-LOW (`aca3554`) | live on perf2bm (R4.3.2, xen-runtime 4.19.6-7): default mode turns `1b` into `2e`, `-e ^]` passes `1b 5b 33 31 6d` unchanged, `c2 9b` passes in both modes |
| 1004 + `xen.logrotate` | guest console logs in dom0 grow with no size limit (weekly rotation) | 60-MEDIUM | live: one qube grew its log by 3.44 MB/s (about 298 GB/day) with newline-only output and 0.15 MB/s with bulk text; that dom0 had 16 GB free |
| 1200 (`XENMEM_get_mfn_from_pfn`) | RCU and p2m lock leaks on error paths, hardware domain only | C-02; 08-LOW | none; on `main` this is dead code since the stubdom dropped xengt |
| 1017 (IGD opregion) | `fread()` checked with `< 0`, so a failed read grants iomem at an uninitialised address | 08-LOW item 6 | none |
| stubdom QEMU 0017 | `MAP_ANONYMOUS` VBIOS fallback copies zeros | QSTUB-08 (30-MEDIUM) | qubes-issues#9613's log shows the fallback firing for a real user |
| stubdom QEMU 0004 + gui-agent | surface grant leak (R4.3 `397b35c`), `xen_refs` leak (main `766724f`) | 38-MEDIUM; LXV-05 | none |

Excluded by the brief: `#11403` (stubdom Patch0005) and the release4.3 Patch1011 domctl lock leak (`#226`). C-01 (missing `+ offset` in the same 0301 code as finding-02) was already filed.

## Checked and clean (details and per-file reasons in covered-clean.md)

- XSA-544 does not reach the stubdom kernel. R4.3's stubdom runs Linux 6.6.44 without the XSA-544 patch, and QSB-129 did not update it, but that is correct: the patch fixes a device reference used only by interdomain (backend) event channels, every frontend binds with `dev = NULL` (`events_base.c:1247`, `:1253`), and the stubdom kernel builds frontends only (`evidence/stubdom-xsa544.txt`).
- XSA-545 and XSA-547 are missing from both kernel branches and from upstream 6.18.66 and 7.3.7, and XSA-542 and XSA-548 to 551 are missing from both Xen branches. Qubes' XSA tracker marks each of them "No", so these are maintainer decisions, not gaps (`evidence/qubes-xsa-tracker-verdicts.txt`, `evidence/kernel-xsa-status.txt`).
- Every XSA patch Qubes carries matches the upstream advisory patch line for line: Xen 515, 523, 524, 525 (4.19 set), 535 and 543 in `release4.3`, Linux 544 and 546 in both kernel branches (`evidence/xsa-backport-fidelity.txt`).
- Stubdom QEMU runs under `-sandbox on,obsolete=deny,elevateprivileges=deny,spawn=deny,resourcecontrol=deny` (`rootfs/init:189`), so 0011's extra seccomp rules are live; the stubdom's `vchan-socket-proxy.c` is Xen's plus 0609 with a stricter marker parse.
- dom0-facing tools code holds up against a compromised stubdom or guest: the 0609 reconnect marker only lets a stubdom drop its own QMP connection, 0612's stubdom id comes from guest-read-only `image/device-model-domid`, 0615/0616 only let a guest refuse requests aimed at itself, and 0626 limits the new MSR reads to the hardware domain on single-socket Intel.

## Scope

| Repository | Branch | Head audited | Ships as |
|---|---|---|---|
| QubesOS/qubes-vmm-xen | release4.3 | `9a0e6ec386ae` | xen 4.19.6-7 (R4.3.2, checked on perf2bm and perf3bm, `evidence/shipped-versions.txt`) |
| QubesOS/qubes-vmm-xen | main | `9b0525df4bcc` | xen 4.22.0-1.18 (`rdevel` current-testing) |
| QubesOS/qubes-vmm-xen-stubdom-linux | release4.3 | `45b6b8687b08` | xen-hvm-stubdom-linux 4.3.4-1 (QEMU 9.0.2, Linux 6.6.44) |
| QubesOS/qubes-vmm-xen-stubdom-linux | main | `33cfacfd50a1` | 4.4.0 (QEMU 11.1.3, Linux 6.18.62) |
| QubesOS/qubes-linux-kernel | stable-6.18 | `733174787f5f` | kernel 6.18.66-2 (R4.3.2 default) |
| QubesOS/qubes-linux-kernel | main | `e5a69ec5ac2d` | kernel-latest 7.3.7-2 |

All heads matched `git ls-remote` at 23:17 UTC (`evidence/heads.txt`). The stubdom submodules `qrexec`, `usbproxy` and `pulseaudio/gui-agent` are separate repositories and were not audited here; `qemu/gui-agent` was read for the surface alloc/free path only.

## Not done, and why

- finding-01: no Xen 4.22 boot and no exploit run for any of the four XSAs; the impact is upstream's assessment.
- finding-02: not reproduced and no patch attached (see the report); a backport of `8f36bde2b2a1` would need an AMD host with an XHCI debug controller to test.
- No judge-queue manifests were written: both findings are tracker-only, and the live re-confirmations belong to existing tracker items, which lanes don't edit. Suggestion for the orchestrator: attach `evidence/live-perf2bm/` to tracker items C-04/08-LOW and 60-MEDIUM as bare-metal evidence.

## How this was done

All work in this session ran on `claude-opus-5-5`, with no refusals. The 21:52-22:07 UTC review pass and the first version of finding-01's PoC came from the stopped OpenCode child `ses_d93c1762bffer73ZEK3iP0Rwu9`; every result taken from it was re-run here. Hosts: aws3 for clones, builds and source checks (boot_id `b09c74d7-8e85-44e6-8f77-eae7f8c6831a`); perf2bm, a bare-metal Qubes 4.3.2 dom0 (boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`), for the live checks with one throwaway disposable that was removed together with its console log; aws for this lane directory. The aws3 clones and scratch trees were deleted after the results were copied here.

## Evidence index

- `finding-01/poc/`: `check-xsa-gap.sh`, `build-hyp.sh`, `run-pre-post.sh`, `before.txt`, `after.txt`, `build.txt`, the advisory patches in `xsa/` with `SHA256SUMS`, the 8 added files in `post-patches/`, `INPUTS.txt` (SRPM URL and sha256); `finding-01/patch/` with `apply-check.txt`.
- `finding-02/poc/`: `source-evidence.sh` and its output `source-evidence.txt`, `upstream-8f36bde2b2a1.txt`.
- `evidence/live-perf2bm/`: the live script, its full transcript (`u16-live.out`) and the raw `xl console` captures (`u16/cons-default.raw`, `u16/cons-dash-e.raw`).
- `evidence/`: `duplicate-checks.txt` (tracker and GitHub searches behind every "already filed" and "new" verdict), `shipped-versions.txt`, `stubdom-xsa544.txt`, `kernel-xsa-status.txt`, `qubes-xsa-tracker-verdicts.txt`, `xsa-backport-fidelity.txt`, `heads.txt`, `patch-inventory.txt`, `r43-diffs.txt` (every release4.3 diff as read), `main-vs-r43.txt` (content differences between the two vmm-xen branches), `cleanup.txt` (what was removed from aws3, perf2bm and the workstation).
- `tools/`: `gen_cc.py` (regenerates `covered-clean.md` from the checkouts), `heads.sh`.
