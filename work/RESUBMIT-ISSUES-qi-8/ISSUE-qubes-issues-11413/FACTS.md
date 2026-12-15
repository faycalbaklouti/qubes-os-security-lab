# Fact list for QubesOS/qubes-issues#11413 (D1.1, D1.2)

Written 14 Dec 2026 from the proof README, scripts and logs (tracker commit 670b1371, folder `proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file`), QSB-078 (qubes-secpack 61a418d3), the wording of QubesOS/qubes-issues#9421 (16-issue-9421.txt), the qubes-doc secondary-storage page and the issue as read live on 14 Dec 16:4x UTC. Not from the earlier body.

Placement: V visible, F fold, P proof folder only, X dropped.

| # | Fact | Source | Place |
|---|---|---|---|
| 1 | A fresh 4.3.2 install with the Btrfs layout has no `/etc/lvm/devices/system.devices`; `use_devicesfile=1`, `global_filter` accepts everything, and every running qube's volume is a dom0 loop device LVM is willing to scan | u25vb-vb01.txt; README | V |
| 2 | R4.3 relies on that file: "installer populates the file with device(s) where LVM is used, and then LVM doesn't look at other devices at all" (marmarek, QubesOS/qubes-issues#9421) | 16-issue-9421.txt | V (source of Expected) |
| 3 | When the user later adds an LVM thin pool on a second disk with the guide's commands, `pvcreate` creates the file only if LVM sees no volume group at that moment; otherwise it prints `Not creating system devices file due to existing VGs.` and the system stays without the file | u25vb-vb03b.txt; u25vb-vb03v2.txt control B | V (step 3) |
| 4 | The volume group that keeps the file from being created can be one a qube wrote onto its own volume, or an attached disk that already carries one | u25vb-vb03b.txt; u25vb-vb08.txt part D, D3 | V (one sentence) |
| 5 | A qube on the Btrfs pool then writes a volume group with the same name as the user's onto its `/dev/xvdc`; after that, start, create and resize fail in the LVM pool with `Multiple VGs found with the same name: skipping <vg>`, and start works again when that qube stops | u25vb-vb03b.txt (start rc=1, extend rc=1, create rc=1, recovery start rc=0) | V; F (the run) |
| 6 | The first start after the qube's second write can still work (LVM hints); every later operation failed | README; u25vb-vb03b.txt | V (step 5) |
| 7 | The qube has to use the name of the user's volume group, so it has to know or guess it | follows from 5 (the collision is by name) | V (one clause) |
| 8 | This is setup (a) of QSB-078: "use both an LVM storage pool and another non-LVM storage pool". QSB-078 on that setup: a malicious qube "may 'confuse' the LVM in dom0 ... This may prevent many management actions on qubes from being performed, including creating, removing, starting, and resizing", it "could also imitate the disks of other qubes" if it knows dom0's volume group UUID, and dom0's LVM metadata parser is "exposed to untrusted data" | https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt | V (grounds; the worse outcome as not tested) |
| 9 | Shown: only the blocked pool. Nothing in the runs reads or changes another qube's data; imitating other qubes' disks was not tested | README, "Not covered" | V |
| 10 | Precondition: a Btrfs install (not the default layout) to which the user later adds an LVM thin pool (qubes-doc: "This page is intended for advanced users") | README; secondary-storage page | V |
| 11 | `sudo lvmdevices --adddev <new PV>` right before or after `pvcreate` leaves a devices file with only the new PV, and the qube's volume group then has no effect; the same command repairs a system that already has the pool | u25vb-vb08.txt part D (D1, D2); u25vb-vb07.txt part 1 | V (workaround); F (the repair run) |
| 12 | qubes-dist-upgrade stage 5 runs `lvmdevices --refresh --update` on a system without volume groups, which leaves a valid empty devices file; with such a file made first, the qube's volume group has no effect and `vgextend` still works | u25vb-vb06-stage5-btrfs.txt; u25vb-vb03v2.txt arm 2 | V (two sentences, as a suggestion) |
| 13 | An installer change was not built or tested; only the resulting state was | README | V (one clause) |
| 14 | An empty file made with `touch` is not enough (`lvmdevices --check` returns 5) | u25vb-vb03v2.txt | P |
| 15 | Test setup: 4.3.2 from the official ISO in a KVM VM, dom0 not updated (lvm2 2.03.25-4.fc41, qubes-core-dom0 4.3.51-1); the second disk was a LUKS volume on a file-backed loop device; the qube wrote a prepared 2 MiB LVM header | README, Setup | V: release line, "in a KVM VM", step 2; rest P |
| 16 | Not tested: real hardware, UEFI | README | P |
| 17 | QubesOS/qubes-dist-upgrade#26 (ours, open, being revised) is the related problem on upgraded systems | PR snapshot | V (one sentence) |
| 18 | The test qubes were `e2e-u25v-lvmq` (in the new pool) and `e2e-u25v-g` (on the Btrfs pool); public excerpts use `work` and `untrusted` | scripts | F (said in the fold summaries) |
| 19 | Control runs (no volume group visible; empty file first; file removed again; both orders of `--adddev`; attached disk) | README table with one log per row | P (behind the record link) |
| 20 | Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/670b1371eb5669b50d7fdd4b291d1766f0369d12/proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file/README.md | tracker | V |
| 21 | Models (RESUBMIT-ATTRIB/attribution.json): finding unknown, verification Claude Fable 5.2 and Gemini 4 Neon, review Claude Opus 5.5; this text Claude Fable 5.2; critics of this text from the council record | attribution.json | V (model line) |

Thread state: no comment (live read 14 Dec 16:4x UTC, body sha256 bf5b635c... equal to the snapshot). Labels: P: minor, needs diagnosis, C: storage, affects-4.3; no `security` label. No linked PR of ours for this issue. Nobody has quoted any sentence of the body.

Kind: the kind review (R/SEC-KIND-XFAM) looked only at bug-to-sec retitles and says nothing about this issue; see PLAN.md D1.

## Additional references for the fourth review

- The archived official guide, `https://doc.qubes-os.org/en/latest/user/advanced-topics/secondary-storage.html`, identifies the audience as "advanced users" and includes the heading "For LVM". Source: first writer's webfetch result ending FDh7y, attempt-1/out.jsonl, 14 Dec. No usage estimate.
- The setup evidence is vb01 lines 30-37. The first run is vb03b section 1, lines 8-62. Its first excerpt quotes 9-62 with the two spellings of the LVM qube's name replaced by its role name. The first quoted error is line 39. The hints rewrite is an observation, not a deduction about why the first attempt worked.
- The repair is part 1 of vb07 (8-36; excerpt 21-36). In the archived test script `vb-07-last-checks.sh` the target is stopped after a successful start. None of the intervening checks stops the other qube before cleanup of part 1. The proof comparison and this ordering support the distinction between startup after shutdown and repair while the other qube was still up.
- The preventive result comes from part D, D1 of vb08 at lines 196-211. It used a different test mapping. The empty file was tested as a resulting state. The proof README explains the existing use of `lvmdevices --refresh --update` on the upgrade path.
- Related upgrade pull request: QubesOS/qubes-dist-upgrade#26, "Build the LVM devices file only from devices R4.2 used [sec:mid]", checked in the lab snapshot. It concerns device selection during an upgrade. There is no installer PR for this report.
- Prior review credits: the attached COUNCIL-SUMMARIES.md covers rounds 1 and 2. The attached SUMMARY.md is round 3. The third slot records work by Fable and a final verdict returned by Opus. Both models are credited. There are three critiques, not four.
