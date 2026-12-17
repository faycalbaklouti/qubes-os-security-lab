# PROOF-REPAIR-20261217: restoring the evidence the 16 Dec copy dropped

None of the 9 published pages on the list was missing anything: every file their READMEs name exists at the commits their issues, PRs and queue items link, so the tracker needed no change and this lane pushed nothing. Of the 46 unpublished folders, 28 now hold the logs and screenshots they lost (392 files, each byte-identical to its source), 1 had lost nothing, and 17 couldn't be restored. 16 of those come from lanes that ran on lanes4, which has been unreachable since the 15 Dec cloud-account outage, so their originals are probably still there. The 17th, EXP-U63, lost its evidence for good, because its lab and scratch copies were deleted after the copy to the lab host.

skills loaded: qubes-description-quality, qubes-code-quality, clear-human-communication 2026-12-17T02:35Z (no compaction since)

## What the earlier count meant

EXP-U50-01-FABLE-R6 counted lab folders with no `.log` or `.png` whose README names such a file. I reran that scan at 02:30Z and got the same 9 published folders. There were now 45 unpublished folders instead of 46, because R6 had since published `QubesOS__qubes-issues__6768-prompt-under-qube-popup` from its rebuilt copy. I kept the old lab copy of that folder (in EXP-U50-01-FABLE) as the 46th row, so the list is the same 55.

The scan compared each lab README with the tracker. That's why the 9 published pages looked empty:

- 7 of them (11350-v3, 11351-v3, 11358, 5-rev, 1029-r3, 363-r3, 366-r3) keep no logs of their own. Their READMEs link the logs and screenshots of a sibling record by permalink or by a relative path. I checked each link at the commit the queue item pins and at origin/main: every target exists. GitHub's LFS store serves every linked image (16 checks across the pinned commits, all HTTP 206, `image/png`).
- On alex-schose v1.2.0-review, `picture.png` and `app.png` are test files the script created in qubes, not proof files.
- 11050-unlock was published from T11050-UNLOCK-CLAUDE's rewrite, which links only files that exist (20 links, all present at `5d163bd3`). The older README in T11050-UNLOCK's lab folder names six logs, `screens/` and `scripts/drive.py.batch1`. Nothing links that README.

## How the files were restored and checked

The files that were dropped are exactly the ones the tracker's work mirror leaves out, so the 16 Dec restore most likely came from that mirror. `work_sync.py` carries only small UTF-8 text files with listed extensions, and git ignores `*.log` outside `proofs/`. So the copy dropped every `.log`, every image or binary (`.png`, `.webm`, `.bin`, `.pcap`, `.c`, `.rs`, ...), every file over 1 MB, and folders that contain a `Makefile`, `.gitignore` or similar.

For each lab folder I looked for full copies of the same folder on aws2, in other lanes' work, staging and review dirs. I used a copy only if every file the lab folder still has (README included) is byte-identical in it. From that copy I restored only files the work mirror could not have carried. No text file the lab folder had lost for another reason was brought back. Where several such copies existed, they never disagreed on a restored file's hash.

Four superseded folders (156-rev-zlib, 157-reverted-run, 11376-steps, 11378-steps) have no copy on aws2. Their published sibling holds the same run. Most of each lab folder's files are byte-identical in the sibling (9 of 11, 4 of 5, 3 of 4 and 4 of 5). The README is among those that differ, because the sibling's was rewritten later. The README's numbers and quoted strings appear in the sibling's logs, and those logs carry no scrubber placeholders. I copied those 7 files as raw blobs from origin/main `510958be`. They are the published bytes of the same run, not a byte check against the lost originals.

Checks after the copy, on the lab host:

| Check | Result |
|---|---|
| sha256 of every restored file against its source | 392 of 392 identical |
| The publishing step's own README check (`EVIDENCE_CHECK` of `proof_step.py`) | 26 of 28 restored folders pass. VCHAN-49 and REYNIR-20 fail only on README globs (`raw/dom0-*.log`, `raw/out/*/ssh-unikernel-console.txt`), which match 6 and 2 files |
| Quoted lines of README code blocks found in the folder's files | all output lines found where a README quotes output (48/48, 61/61, 9/9, 12/14). The rest are commands or tables built from JSON |
| Versions, hashes and boot ids in 8 READMEs that have queue items | nearly all found in the restored logs; the rest are release numbers, base commits and upstream PR heads |
| `git check-ignore` in the tracker | 0 restored files ignored (logs are re-included by `!proofs/**/*.log`) |
| The tracker's secret-scan patterns, EC2 host names, lab host names | no hits except `perf3bm` in REBASE-1006's journals, which `publish_proof.py` scrubs |
| Three restored screenshots viewed | real full-screen captures that match their captions (EXP-U50 GUI-domain checks, EXP-U53 chooser, VCHAN #49 terminal) |

I rewrote no file's content and no README. Restored files went in with `rsync -a --ignore-existing`, so no existing file was overwritten.

## One row per folder

"Missing before" lists the proof files the lab README named that the folder lacked. "Still missing" leaves out names of files inside qubes or dom0, and files that exist in a subfolder under the same name. "Lab only" means the publishing step will publish the folder if a live queue item points at it. Most of these items are held or done, see below.

| # | Lane / folder | Published | Missing before | Restored (count, source) | Still missing | Publishing commit |
|---|---|---|---|---|---|---|
| 1 | COMMUNITY-SEC-DRAFT / alex-schose__qubes-mcp__v1.2.0-review | yes | none (`picture.png`, `app.png` are test files the script made in qubes) | - | none | none needed: page complete at `0140b610` and main |
| 2 | EXP-U35 / rutabaga-cross-domain-guest-commands | no | 1: `logs/xdomain-stock-rutabaga-0.1.90.log` | 11 from aws2 `/srv/lanes/EXP-U35-F07-FABLE/in/EXP-U35/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 3 | EXP-U35 / virtgpu-host-xen-grant-lifetime | no | 1: `logs/live-xen-single-qube-first-attempt.log` | 17 from aws2 `/srv/lanes/EXP-U35-F07-FABLE/in/EXP-U35/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 4 | EXP-U39 / xenproject__xen__h3-msix-desc-rcu-nested-vtd | no | 6: `traces/01-stock-debug-race.log`, `traces/04-patched-release-race.log`, `traces/05-stock-debug-destroy-stress.log`, … | 10 from aws2 `/srv/lanes/EXP-U39-XEN-FABLE/in/EXP-U39/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 5 | EXP-U39 / xenproject__xen__msi-mode-switch-mmio-ro | no | 5: `traces/01-before-stock-debug.log`, `traces/02-after-patched-debug.log`, `traces/03-before-stock-release.log`, … | 6 from aws2 `/srv/lanes/EXP-U39-XEN-FABLE/in/EXP-U39/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 6 | EXP-U41 / QubesOS__qubes-core-admin__1013 | no | 1: `pr1013-upstream-after.log` | 11 from aws2 `/srv/lanes/EXP-U41-ver/work/EXP-U41/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 7 | EXP-U41 / linux__igb__vf-mac-filter-hijack-and-flr-leak | no | 3: `linux-6.18.66-patched.log`, `nested-qubes-01-vf-reuse.log`, `nested-qubes-02-spoof-and-policy.log` | 6 from aws2 `/srv/lanes/EXP-U41-ver/work/EXP-U41/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 8 | EXP-U43-ver / alex-schose__qubes-mcp__exp-u43-ver | no | none (`vault-icon.png`, `/home/user/victim.png` are files inside qubes) | - | none | lab only |
| 9 | EXP-U44-ver / QubesOS__qubes-app-u2f__exp-u44-ver | no | 5: `traces/01_env_and_f03.log`, `traces/02_clean_and_scoping.log`, `traces/03_finding01_live.log`, … | 5 from aws2 `/srv/lanes/EXP-U44-ver/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 10 | EXP-U46-ver / QubesOS__openqa-tests-qubesos__safe-repo-artifact-unpack | no | 2: `openqa-three-arm-e2e.log`, `pyflakes-check.log` | 2 from aws2 `/srv/lanes/EXP-U46-FABLE-PR/work/evidence/EXP-U46-ver/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 11 | EXP-U50-01-FABLE / QubesOS__qubes-issues__6768-prompt-under-qube-popup | yes | published page: none (rebuilt by EXP-U50-01-FABLE-R6, 202 files). Old lab copy: 99 logs and PNGs | 99 from aws2 `/srv/lanes/SG-EXP-U50-01/work/proof/…` | none | none needed: page complete at `5aad2690` |
| 12 | EXP-U50 / QubesOS__gui-domain__vnc-gui-domain-checks | no | 1: `media/gui-domain-checks.png` | 25 from aws2 `/srv/lanes/EXP-U50/out/lane/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 13 | EXP-U50 / QubesOS__qubes-core-qrexec__prompt-hidden-by-qube-popup | no | 3: `decisions.txt`, `media/prompt-hidden-at-enter-four-desktops.png`, `media/qrexec-prompt-hidden-by-qube-popup-enter-approves.webm` | 11 from aws2 `/srv/lanes/EXP-U50/out/lane/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 14 | EXP-U50 / xfce__xfce4-screensaver__lock-not-drawn-after-xfwm4-restart | no | 1: `media/lock-screen-after-xfwm4-restart-dom0-and-gui-domain.png` | 28 from aws2 `/srv/lanes/EXP-U50/out/lane/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 15 | EXP-U51 / QubesOS__qubes-doc__gui-domain-admin-rights | no | 3: `logs/20-guiA.log`, `logs/21-guiBC.log`, `logs/22-gui-arms.log` | 4 from aws2 `/srv/lanes/EXP-U51/out/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 16 | EXP-U52-ver / slchris__qubes-air__remotevm-proxy-policy-bypass | no | 1: `air-real-v023-3arm-scrubbed.log` | 1 from aws2 `/srv/lanes/COMMUNITY-SEC-DRAFT/ev/EXP-U52-ver/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 17 | EXP-U52 / slchris__qubes-air__remotevm-proxy-policy-bypass | no | 1: `air-live-3arm-bm.log` | 1 from aws2 `/srv/lanes/COMMUNITY-SEC-DRAFT/ev/EXP-U52/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 18 | EXP-U53 / qubes-app-split-browser__bookmark-principal | no | 5: `bookmarks.tsv`, `screenshots/patched-utf8-fresh-chooser.png`, `screenshots/revert-about-config-tab.png`, … | 34 from aws2 `/srv/lanes/EXP-U53-ver/tmp/inspect/EXP-U53/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 19 | EXP-U54-BSD-GUESTS-ver / Nio692001__qubes-bsd-guests__openbsd-drop1-ver | no | 9: `02-binary-and-kernel-disas.log`, `03-live-dom0-syspatch.log`, `04-live-baremetal.log`, … | 5 from aws2 `/srv/lanes/COMMUNITY-SEC-DRAFT/ev/EXP-U54-BSD-GUESTS-ver/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 20 | EXP-U54-BSD-GUESTS / Nio692001__qubes-bsd-guests__openbsd-drop1 | no | 14: `logs/01-release-verify.log`, `logs/02-image-inspect.log`, `logs/10-live-install.log`, … | 14 from aws2 `/srv/lanes/COMMUNITY-SEC-DRAFT/ev/EXP-U54-BSD-GUESTS/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 21 | EXP-U63 / QubesOS__qubes-issues__whonix-tags-deferred-template | no | 18: `logs/00-versions.sh.log`, `logs/01-update.sh.log`, `logs/02-policy.sh.log`, … | - | gone: 15 logs, 3 screenshots. Lab overlay on aws4 and aws2 scratch were deleted after the copy to the lab host (its SUMMARY). A re-run needs a Qubes OS 4.4 nested lab; every KVM host is down | lab only (published with its queue item, if any) |
| 22 | EXP-U64-F02-WRITER / seabios__cbfs-payload-unmeasured | no | 8: `logs/roms/A.config`, `logs/roms/A.seabios-rev`, `logs/runs/<boot>/`, … | - | lanes4; superseded by published `proofs/seabios__seabios__cbfs-payload-unmeasured` (`7e36b1be`), which item SG-D2-EXP-U64-F02-FACTS links | lab only (published with its queue item, if any) |
| 23 | EXP-U64-ver / seabios-cbfs-payload-unmeasured | no | 4: `logs/A-probe/serial.log`, `logs/A.config`, `logs/variants.log`, … | 15 from aws2 `/srv/lanes/EXP-U64-ver/work/deliver/EXP-U64-ver/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 24 | EXP-U66-ver / Nio692001__qubes-bsd-guests__openbsd-drop2-base-errata | no | 2: `logs/static-drop2.log`, `logs/template-drop2.log` | 2 from aws2 `/srv/lanes/COMMUNITY-SEC-DRAFT/ev/EXP-U66-ver/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 25 | REBASE-1006 / QubesOS__qubes-core-admin__1006-rebased | no | 9: `raw/run1/logs/recovery.log`, `raw/run1/logs/run.log`, `raw/run3/logs3/run3.log`, … | 32 from aws2 `/srv/lanes/REBASE-1006/work/proof/…` | none | lab only (published with its queue item, if any) |
| 26 | RESUBMIT-CODE-Whonix-whonix-firewall-w2 / Whonix__whonix-firewall__22-revision | no | 7: `logs/1-stock.log`, `logs/2-revision-install.log`, `logs/2-revision-timesync.log`, … | - | lanes4: 7 (`logs/1-stock.log`, `logs/2-revision-install.log`, …) | lab only (published with its queue item, if any) |
| 27 | RESUBMIT-CODE-Whonix-whonix-firewall-w2 / Whonix__whonix-firewall__23-revision | no | 9: `logs/1-stock.log`, `logs/2-revision-install.log`, `logs/2-revision.log`, … | - | lanes4: 9 (`logs/1-stock.log`, `logs/2-revision-install.log`, …) | lab only (published with its queue item, if any) |
| 28 | RESUBMIT-CODE-builderv2 / QubesOS__qubes-builderv2__copy-out-isolation-r2 | no | 12: `logs/attempts/`, `logs/build-stock.log`, `logs/build-with-change.log`, … | - | lanes4: 12 (`logs/attempts/`, `logs/build-stock.log`, …) | lab only (published with its queue item, if any) |
| 29 | RESUBMIT-CODE-core-admin-client-w2a / QubesOS__qubes-core-admin-client__541-r2 | no | 3: `raw/run-541.log`, `raw/calls-<arm>-<window>.txt`, `raw/start-daemon-<arm>.log` (the `r*-*.txt` CI files it also names are in `ci/`) | - | lanes4: 3 (`raw/run-541.log`, `raw/calls-*`, `raw/start-daemon-*`) | lab only (published with its queue item, if any) |
| 30 | RESUBMIT-CODE-core-admin-client-w2a / QubesOS__qubes-core-admin-client__543-r2 | no | 1: `raw/run-c543c.log` | - | lanes4; the first record's `raw/run-c543c.log` is public at `fd4738b4`, not copied: no other file of this folder matches that record | lab only (published with its queue item, if any) |
| 31 | RESUBMIT-CODE-core-admin-client / QubesOS__qubes-core-admin-client__546-r2 | no | 5: `logs/ci-job-main.log`, `logs/ci-job-revision.log`, `logs/real-templates.log`, … | - | lanes4: 5 (`logs/ci-job-main.log`, `logs/ci-job-revision.log`, …) | lab only (published with its queue item, if any) |
| 32 | RESUBMIT-CODE-core-admin-linux / QubesOS__qubes-core-admin-linux__254-keyring-rpmcanon | no | 11: `logs/<build>-fake.log`, `logs/<build>-j5.log`, `logs/<build>-real.log`, … | - | lanes4; the first record's `SWAP.log`, `setup.log`, `labfix.log` belong to an earlier run, not copied | lab only (published with its queue item, if any) |
| 33 | RESUBMIT-CODE-linux-utils-w2 / QubesOS__qubes-linux-utils__156-rev-zlib | no | 3: `logs/debian.log`, `logs/fedora-and-dom0.log`, `logs/followup.log` | 3 from tracker `proofs/QubesOS__qubes-linux-utils__156/` at `510958be` | none | lab only (published with its queue item, if any) |
| 34 | RESUBMIT-CODE-linux-utils-w2 / QubesOS__qubes-linux-utils__157-reverted-run | no | 1: `logs/runs.log` | 1 from tracker `proofs/QubesOS__qubes-linux-utils__157/` at `510958be` | none | lab only (published with its queue item, if any) |
| 35 | RESUBMIT-CODE-manager-w2 / QubesOS__qubes-manager__487-revision | no | 18: `logs/1-official.log`, `logs/2-with-the-commit.log`, `logs/2a-pr-head.log`, … | - | lanes4: 18 (`logs/1-official.log`, `logs/2-with-the-commit.log`, …) | lab only (published with its queue item, if any) |
| 36 | RESUBMIT-ISSUES-qi-3 / QubesOS__qubes-issues__11365-same-ip-firewall | no | 2: `run.log`, `workaround.log` | - | lanes4: 2 (`run.log`, `workaround.log`) | lab only (published with its queue item, if any) |
| 37 | RESUBMIT-ISSUES-qi-3 / QubesOS__qubes-issues__11366-split-gpg2-signing-prompt | no | 3: `prompts.log`, `run-first-buffered.log`, `run.log` | - | lanes4: 3 (`prompts.log`, `run-first-buffered.log`, …) | lab only (published with its queue item, if any) |
| 38 | RESUBMIT-ISSUES-qi-3 / QubesOS__qubes-issues__11371-disposable-tags | no | 1: `run.log` | - | lanes4: 1 (`run.log`) | lab only (published with its queue item, if any) |
| 39 | RESUBMIT-ISSUES-qi-4 / QubesOS__qubes-issues__11374-unit-test | no | 1: `run.log` | - | lanes4: 1 (`run.log`) | lab only (published with its queue item, if any) |
| 40 | RESUBMIT-ISSUES-qi-4 / QubesOS__qubes-issues__11376-steps | no | 1: `run.log` | 1 from tracker `proofs/QubesOS__qubes-issues__11376-steps-20261215/` at `510958be` | none | lab only (published with its queue item, if any) |
| 41 | RESUBMIT-ISSUES-qi-4 / QubesOS__qubes-issues__11378-steps | no | 3: `after.log`, `policy-register.log`, `run.log` | 2 from tracker `proofs/QubesOS__qubes-issues__11378-steps-20261214/` at `510958be` | none | lab only (published with its queue item, if any) |
| 42 | RESUBMIT-ISSUES-qi-5 / QubesOS__qubes-issues__11383-steps | no | 1: `run.log` | - | lanes4: 1 (`run.log`) | lab only (published with its queue item, if any) |
| 43 | RESUBMIT-ISSUES-qi-5 / QubesOS__qubes-issues__11386-steps | no | 1: `run.log` | - | lanes4: 1 (`run.log`) | lab only (published with its queue item, if any) |
| 44 | RESUBMIT-ISSUES-qi-5 / QubesOS__qubes-issues__11387-steps | no | 1: `run.log` | - | lanes4: 1 (`run.log`) | lab only (published with its queue item, if any) |
| 45 | RESUBMIT-V3-ISSUES-qi-1 / QubesOS__qubes-issues__11350-v3 | yes | none (links `run11350.log` in `proofs/QubesOS__qubes-issues__11350` at `a18ea573`, present) | - | none | none needed: complete at `f9fb0954` |
| 46 | RESUBMIT-V3-ISSUES-qi-1 / QubesOS__qubes-issues__11351-v3 | yes | none (embeds a PNG of `proofs/QubesOS__qubes-gui-daemon__193-revision` at `a18ea573`, present, LFS served) | - | none | none needed: complete at `f9fb0954` |
| 47 | RESUBMIT-V3-ISSUES-qi-5 / QubesOS__qubes-issues__11358 | yes | none (`raw/run-c543c.log` is the text of a link into `proofs/QubesOS__qubes-core-admin-client__543` at `fd4738b4`, present) | - | none | none needed: complete at `e6eca989` |
| 48 | RESUBMIT-V3-ansible-collections / QubesOS__qubes-ansible-collections__5-rev | yes | none (11 links into `proofs/…split-gpg-import-prompt` at `85ba428b`, all present) | - | none | none needed: complete at `e6bda377` |
| 49 | RESUBMIT-V3-core-admin / QubesOS__qubes-core-admin__1029-r3 | yes | none (quotes the `dom0.log` files of `proofs/QubesOS__qubes-core-admin__1029-r2` at `cafd1413`, 8 present) | - | none | none needed: complete at `e6bda377` |
| 50 | RESUBMIT-V3-desktop-linux-manager / QubesOS__qubes-desktop-linux-manager__363-r3 | yes | none (2 screenshots in the `363-r2` folder, present, LFS served) | - | none | none needed: complete at `56781a77` |
| 51 | RESUBMIT-V3-desktop-linux-manager / QubesOS__qubes-desktop-linux-manager__366-r3 | yes | none (2 screenshots in the `366-r2` folder, present, LFS served) | - | none | none needed: complete at `56781a77` |
| 52 | RESUBMIT-V3-gui-daemon-3 / QubesOS__qubes-gui-daemon__197-revision | no | 3: `build/check.log`, `harness/`, `harness/harness.log` | 12 from aws2 `/srv/lanes/PREJUDGE-20261216-0757-3/work/RESUBMIT-V3-gui-daemon-3/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 53 | REYNIR-19-REPLY / reynir__qubes-mirage-ssh-agent__20-rebase | no | 4: `raw/build/qubes-ssh-agent-xen.opam.locked`, `raw/out/*/ssh-unikernel-console.txt`, `raw/run-all.log`, … | 7 from aws2 `/srv/lanes/REYNIR-19-REPLY/tmp/out/proof-for-publish/…` | none | lab only (published with its queue item, if any) |
| 54 | T11050-UNLOCK / QubesOS__qubes-issues__11050-unlock | yes | published page: none (rewrite from T11050-UNLOCK-CLAUDE, 20 links present). Lab copy: its older README names 6 logs, `screens/`, `scripts/drive.py.batch1` | - | lab copy only: those files (lanes4) | none needed: page complete at `5d163bd3` |
| 55 | VCHAN-49-REV / QubesOS__qubes-core-vchan-xen__49-rebase-866285a | no | 16: `gui-pr-dom0.png`, `gui-pr-vm-p1.png`, `gui-pr-vm-p4.png`, … | 27 from aws2 `/srv/lanes/VCHAN-49-REV/publish/…` | none | lab only (published with its queue item, if any) |

## Not restored, and how to bring them back

When lanes4 (root on aws4) answers again, these lane dirs probably still hold the originals: `/srv/lanes/<lane>/`, in the lane's `proof-for-publish/<folder>/` or its staging copy. Copy only files that are missing, with `rsync --ignore-existing`, after checking that the copy's other files match the lab folder byte for byte.

| Folder | Queue state |
|---|---|
| RESUBMIT-CODE-Whonix-whonix-firewall-w2 / Whonix__whonix-firewall__22-revision, 23-revision | no item |
| RESUBMIT-CODE-builderv2 / copy-out-isolation-r2 | no item |
| RESUBMIT-CODE-core-admin-client-w2a / 541-r2, 543-r2 | no item |
| RESUBMIT-CODE-core-admin-client / 546-r2 | no item (546-r3 is published) |
| RESUBMIT-CODE-core-admin-linux / 254-keyring-rpmcanon | no item |
| RESUBMIT-CODE-manager-w2 / 487-revision | no item |
| RESUBMIT-ISSUES-qi-3 / 11365, 11366, 11371 | no item |
| RESUBMIT-ISSUES-qi-4 / 11374-unit-test | RESUBMIT-ISSUES-qi-4-qubes-issues-11374 held, never to be posted |
| RESUBMIT-ISSUES-qi-5 / 11383, 11386, 11387 | the done V3 items link newer published folders; RESUBMIT-ISSUES-qi-5-qubes-issues-11386 held, never to be posted |
| EXP-U64-F02-WRITER / seabios__cbfs-payload-unmeasured | superseded by published `proofs/seabios__seabios__cbfs-payload-unmeasured` (`7e36b1be`), which the sent SG-D2 mail links |
| T11050-UNLOCK / 11050-unlock (lab copy only) | the published page is complete; item T11050-UNLOCK-reply links it |

EXP-U63 / QubesOS__qubes-issues__whonix-tags-deferred-template is gone: 15 logs and 3 screenshots. Its SUMMARY says the aws4 lab overlay (`/srv/e2e/u63`) and the aws2 scratch dir were deleted once the lab host copy was final, and that copy is the one the 16 Dec restore emptied. No queue item points at it. A re-run needs a Qubes OS 4.4 nested lab, and aws3, aws4 and e2e1 all time out on ssh. Its README names files that don't exist, so it should not be published as it stands. Publishing it needs a re-run, or a Claude rewrite of the README that says plainly what is missing, with a cut-only review by another model family.

None of the live queue items was waiting on the restored folders. The held ones are held for other reasons: superseded (EXP-U41 x3, EXP-U46-ver, EXP-U51), the 14 Dec stop on non-security submissions (REBASE-1006, VCHAN-49), or waiting for reynir (REYNIR-20). EXP-U64-ver's mail item was archived at 02:40Z as superseded once the SG-D2 mail was sent. The restored folders are complete for whichever lane publishes them next.

## For the orchestrator: two gaps in the publishing check

`EVIDENCE_CHECK` in `proof_step.py` treats every backticked `logs/...` or `raw/...` text as a literal path. So it would hold complete folders whose README names a set of files with a glob or a placeholder: VCHAN-49 (`raw/dom0-*.log`), REYNIR-20 (`raw/out/*/...`), 254-rpmcanon (`logs/<build>-fake.log`, `logs/install-*.log`), 541-r2 (`raw/calls-<arm>-<window>.txt`) and F02-WRITER (`logs/runs/<boot>/`). It would also hold 11358 for the backticked text of a permalink to another folder. Reading `<...>` and `*` as wildcards, and skipping backticked text that is a link's own text, would remove these.

It never checks bare file names. A README that names `run.log` or `workaround.log` without a folder passes with the file missing, which is the case for all nine RESUBMIT-ISSUES folders above. A check by basename over the folder's whole tree would catch them. Findings lanes also publish lab folders with `publish_and_push.py` directly, so these folders never pass through this check. I didn't change either tool.

## Other published pages whose README names a missing file (outside the 55)

I ran the same check on all 645 published pages at origin/main. Every link to another tracker page resolves. 12 pages name an evidence file the page doesn't have. Only 855-benchmarks was first published after the 16 Dec copy, and its files are there under another folder, so none of these gaps comes from the copy. I didn't change them.

| Page | README names | What the page has |
|---|---|---|
| QubesOS__qubes-core-admin__1006-maxmem-latency | `logs/L1-meminfo-rate.txt` | `raw/logs/L1-meminfo-rate.txt` (wrong path in the README) |
| QubesOS__qubes-core-admin__855-benchmarks | `logs/integ-stock-test000.log`, `logs/integ-*.log`, `logs/inproc-ben-rebased-pass*.log` | all under `results/logs/` (wrong path) |
| linux__xen-gntalloc-x86__e2e-2026-12-12 | `logs/boots.tsv`, `logs/console-by-boot/`, `logs/console-all-e2e-gx-pv.log` | the first two under `xen-1/logs/`; the third is absent (perhaps over the publisher's 8 MB limit) |
| QubesOS__qubes-gui-daemon__193-revision | `logs/build/` | absent; `publish_proof.py` skips folders named `build` unless the source is a proof-for-publish folder |
| QubesOS__qubes-issues__2055-sd-udev, QubesOS__qubes-linux-utils__udev-block-many-partitions | `logs/phase-stock2.log`, `logs/run2/empty-slot-rebuild-and-boot.log` | absent; files of those names are in EXP-U32's 11407-sd-card proof on aws2 (same run not checked) |
| QubesOS__qubes-ansible__qubes-proxy-hardening, QubesOS__qubes-core-admin-linux__254-keyring, QubesOS__qubes-core-admin__1000-r3, QubesOS__qubes-core-admin__1032-r3, robur-coop__qubes-miragevpn__25-rework, xenproject__xenvbd__live-sector-size-memory-leak | `logs/lab-finish.log`, `logs/versions.txt`, `logs/run1/` (twice), `raw/build-head-tail.txt`, `logs/run-test.log` | absent; not traced |

## A hold I placed by mistake

At 02:43Z I put `JUDGE-QUEUE/held/T11050-UNLOCK-reply.md` on the open maintainer reply for QubesOS/qubes-issues#11050. I believed its proof page lacked its logs, but I had read the lab README instead of the published one. At 02:44Z I moved the hold note to `held-archive/T11050-UNLOCK-reply.md.released-20261217T024432Z-proof-repair-mistaken-hold`, with the reason added. No judge had claimed the item before the release. It was posted at 02:57:37Z (https://github.com/QubesOS/qubes-issues/issues/11050#issuecomment-7793404473) and links the complete page at `5d163bd3`. Nothing else in the queue was touched.

## Not done

- No tracker push: nothing published needed a change. aws2 has no GitHub credential anyway (`gate_push.py` reads it on the workstation).
- No README was changed, so no council or cut-only review round was needed.
- No test was re-run. EXP-U63's test needs a Qubes OS 4.4 nested lab on a KVM host, and aws3, aws4 and e2e1 are unreachable. The bare-metal hosts answer, but they run 4.3.2. No VM was started.
- The lanes4 folders wait for the cloud-account fix, which needs the user.

## Model record

| Step | Model | Source |
|---|---|---|
| Inventory, source search, restores, checks, the hold and its release, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), every assistant message, no refusal fallback | this session's transcript on aws2 (`/srv/lanes/PROOF-REPAIR-20261217/out.jsonl`) |

No text for posting, no README and no code was written, so there was nothing for another family to review.

## Files

Lab host `/srv/qubes-lab/runs/completion-20261212/PROOF-REPAIR-20261217/`: this SUMMARY.md, STATUS, NOTES.md (skills line), `restore-manifest.tsv` (sha256, size, lab path, source and reason for each of the 392 files), and `work/`. `work/` holds the scan and check scripts and their JSON output: `scan1.json`, `sel55.json`, `lab-manifest55.json`, `restored-aws2.json`, `restored-tracker.json`, `post-restore-check.json`, `final-state.json`, `published-evidence-gaps-real.json`, and the hold and release notes. aws2 scratch: `/srv/lanes/PROOF-REPAIR-20261217/tmp/`, including the file index of all lane dirs (`aws2-index.tsv`).
