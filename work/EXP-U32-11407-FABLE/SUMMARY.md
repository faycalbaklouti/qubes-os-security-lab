# EXP-U32-11407-FABLE: in-place rewrite of QubesOS/qubes-issues#11407

Lane run on aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636); lab host aws (boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725). Nothing was posted, edited or published. No VM was started; two short checks ran on standing dom0s and left them as they were (see "Workaround check").

## Result

- `body.md` (v9) and `title.txt` in this folder: the new body and title of QubesOS/qubes-issues#11407, for a judge to apply in place.
- Queue item: `JUDGE-QUEUE/items/EXP-U32-11407-FABLE.json` (kind `issue-edit`, `not_before` empty, see "Departures from the brief").
- Proof folder to publish first: `proof-for-publish/QubesOS__qubes-issues__11407-sd-card/` (49 files, 1.4 MB, 6 PNG screenshots for LFS). Its README permalink replaces the single `<PROOF_URL>` in `body.md`.
- Council record: `COUNCIL/EXP-U32-11407/`, rounds 1 to 10 (see "Council"). Plan: `PLAN.md`. Answers: `round-1-RESPONSES.md` to `round-10-RESPONSES.md`.
- Style checks: `style-check-body.txt` (body.md v9 with the title: 0 FAIL, 1 WARN) and `style-check-proof-readme.txt` (final proof README: 0 FAIL, 2 WARN).
- Workaround record: `workaround-check.txt` (internal, both checks); the run of the published commands is also in the proof folder.

## Title

`dom0 boots an untrusted root file system from a second disk or SD card [sec:mid]` (70 characters before the tag, no `component:` prefix). It was `dom0 initramfs boots a qubes_dom0 volume group from any internal disk, ignoring the LVM devices file [sec:mid]`. The old title implied that removable media can't trigger the bug.

## The corrected statements

| Old body | New body | Evidence |
|---|---|---|
| Anti Evil Maid doesn't help: "someone with brief physical access on an Anti Evil Maid setup (AEM measures the boot files, not other disks)" | "I didn't test Anti Evil Maid, but its source shows that a later check should stop this boot. The `anti-evil-maid-check-mount-devs` service runs after the LUKS unlock and before the root file system is mounted. It stops the boot when the root volume isn't on dm-crypt." | qubes-antievilmaid c085d776: the service file (`After=cryptsetup.target`, `Before=sysroot.mount`) and the script (`die "AEM: (bogus?) root device found not encrypted!"`); not tested live |
| Attacker: someone who can write a second disk, a dual-boot OS, or brief physical access | Brief summary opens with the compromised qube: "A malicious qube could make dom0 boot a root file system that the qube wrote, with the user's LUKS volume unlocked. The qube controls the contents of an SD card or a second internal disk that the user has attached to it with `qvm-block`." | `qvm-block attach` gives the qube the whole card read-write (`logs/qube-attach-write.txt`); EXP-U32-ver attacker scope |
| (physical access mixed into the grounds) | Additional information, before the Anti Evil Maid paragraph: "Someone with brief physical access could insert such a card too. The card leaves the installed boot files unchanged. So the signed UKI would still pass its signature check, and Anti Evil Maid would still show its secret before the passphrase prompt." | QSB-111 (physical access is outside the Qubes security model); proof README ("The AEM secret should still show ... because no measured file changes") |
| "USB disks don't work for this: a default hostonly initramfs has no USB storage driver." | A PCI SD card reader stays in dom0; a kernel update adds the SD driver to the initramfs once a card was inserted since boot; the no-hostonly initramfs had it too; the signed UKI uses no-hostonly mode | `qubes-pciback.sh` hides only classes 02 and 0c03; run 1 and run 2 logs; `vmm-xen-unified.spec.in` |
| Steps and trace for the second disk | Steps and trace for the SD card; the second disk is one line ("without step 3"); its two records stay linked. Step 2 gives the QEMU arguments as the lab ran them and the device id for `blockdev-change-medium` | proof README, run 1; `scripts/boot-u32.sh` |
| Fix: #255 copies the devices file into hostonly images | "QubesOS/qubes-core-admin-linux#255 proposes a fix. With the devices file included, LVM ignored the same card (`Volume group "qubes_dom0" not found`) and dom0 booted its own root file system." Nothing about the unpublished no-hostonly revision | run 1 and run 2 hostonly arms |
| Workaround: three commands, no recorded run | The same three commands, unchanged, now run as published (see "Workaround check") | proof README, section "Workaround"; `logs/workaround-commands.txt` |
| (no related issue named) | "QubesOS/qubes-issues#2055 tracks assigning card readers to the USB qube by default.", after the sentence saying a PCI SD card reader stays in dom0 | #2055, open maintainers' issue "Assign memory card readers to USB qube by default" (`C: core`, `P: default`) |

## Departures from the brief

- The physical attacker is not in Brief summary. The brief listed both attackers there. Round 5, the arbiter round, split on that sentence; the evidence decided it. QSB-111 and D4.2 put physical access outside the `sec` grounds. The old clause ("which matters on systems without Anti Evil Maid") also reasoned backwards: without boot-file checks, physical access can change `/boot` anyway. The user's rule of 14 Dec asks the first lines to say on what grounds the item is a security issue, and those grounds are the qube's. The physical case now sits, corrected, next to Anti Evil Maid. Rounds 6, 7, 9 and 10 confirmed this placement.
- `not_before` is empty instead of 2026-12-14T20:46:00Z. The queue README says lanes leave it empty (user, 14 Dec: "no need for arbitrary delays like 24h for anything"), and the orchestrator cleared the same time on `REV-255-UKI-revision.json`. No sentence of the body depends on the #255 revision, so the edit is correct before and after that push.
- The council ran with `--author anthropic/claude-opus-5-5` instead of the brief's `anthropic/claude-fable-5-2`. Opus wrote the text under review, and council.py keeps the author out of the critics; with the Fable flag it would have picked Opus to review its own text.
- Ten council rounds instead of the skill's four plus an arbiter. Round 5 was the arbiter round and split. Round 6 was clean on v6, but its non-blocking points named D0 faults, which the description skill doesn't let a text go out with, so v7 applied them and needed its own round. Round 7 blocked on two points outside the prose (below), which v8 answers. Round 8 was incomplete through a host-wide fault of the critic runs, and round 9 repeated it (clean). Round 9 suggested one related-issue link, which v9 adds, so round 10 judges v9. The judge needs the posted text to be the one a clean last round judged.

## Kind and priority: `sec:mid` kept

Kind (D4.1, D4.1a, D4.2). The attacker is a malicious qube. It controls the contents of an SD card or a second internal disk that the user has attached to it with `qvm-block`. The boundary is qube to dom0: the qube's `/sbin/init` would run as dom0 PID 1 under Xen with the LUKS volume unlocked. The precondition is stated (a PCI SD reader in dom0 or a second disk, the device left in across a reboot, an initramfs with the driver). Shown: the boot of such a card under KVM, and a qube writing to an attached card, in separate runs. D4.2 inputs: not denial of service, not in-VM, not dom0 acting on dom0, and not privileged by design: the running dom0 already refuses LVM data on such a device (`/dev/mmcblk0 excluded: device is not in devices file`), so the initramfs missing the same restriction is the bug. Unlike PCI assignment ([#11323](https://github.com/QubesOS/qubes-issues/issues/11323)), the qube gets nothing beyond the block device. Physical access is out of scope (QSB-111) and is not part of the grounds.

Priority (D4.4). "A qube harming dom0" is a `high` signal, but the chain of conditions keeps it at `mid`: the user attaches the card or disk to the compromised qube and leaves it in across a reboot, and for a card the initramfs must carry the SD driver (a kernel update after card use, or a no-hostonly image). Anti Evil Maid should stop it, by source. No user has reported it, maintainers triaged it on 13 Dec as `P: default` without a `security` label, and a fix PR is open. The verifier also kept `sec:mid`, and so did every council critic. The Bug report template (`P: default`) already matches, and the title tag matches #255.

## Models (which model did which step)

This lane's session changed model several times (transcript `out.jsonl`: claude-fable-5-2, then claude-opus-5-5, then claude-fable-5-2; at about 22:16Z the direct Fable route failed and the session moved to Fable through the gateway, and at about 22:31Z that route failed too and the session moved to Claude Opus 5.5; `PI_MODEL` checked at 19:48Z, 20:03Z, 22:15Z and 22:32Z).

| Step | Model | Source |
|---|---|---|
| Finding, second-disk route (12 Dec) | Claude Fable 5.2 | `RESUBMIT-ATTRIB/attribution.json`, entry for #11407 |
| Verification, second-disk route | Gemini 4 Carbon | attribution.json |
| Review of the original issue (judge) | Claude Opus 5.5 | attribution.json |
| Finding, SD card route (EXP-U32) | Claude Opus 5.5, with Gemini 4 Neon as a refusal fallback during lab debugging | aws2 `/srv/lanes/EXP-U32/out.jsonl`; EXP-U32-ver `verdicts.json` |
| Verification, SD card route (EXP-U32-ver) | Gemini 4 Neon (0 refusals) | aws2 `/srv/lanes/EXP-U32-ver/out.jsonl`; `verdicts.json` |
| This lane: setup reads | Claude Fable 5.2, which declined the writing turn in attempt 1 and again at the start of this session, before writing any text | `attempt-1/out.jsonl` (60 of 510 model-tagged events) and `out.jsonl` |
| This lane until 19:30Z: plan, title, body.md v1 to v7, proof README, answers to rounds 1 to 6, the `--confdir` workaround check on bare metal | Claude Opus 5.5 (refusal fallback for Claude Fable 5.2; never Gemini) | same transcripts |
| This lane from 19:48Z to about 22:31Z: answers to rounds 7 and 8, the run of the published workaround commands, the README's "Workaround" section and its other three changed lines, body.md v8 (step 2 and the model line), the first version of this summary and the queue item | Claude Fable 5.2 (from about 22:16Z through the gateway route) | `out.jsonl`; `PI_MODEL` |
| This lane from about 22:31Z: answers to rounds 9 and 10, the sentence on #2055 in body.md v9, the final summary, the queue item and STATUS | Claude Opus 5.5 (the retry engine's fallback after both Fable routes failed) | `out.jsonl`; `PI_MODEL` |
| Council critics of this text | GPT 6.3 Astra (rounds 2 to 7, 9 and 10), Gemini 4 Neon (rounds 1 to 3 and 5 to 10), Gemini 4 Carbon (rounds 1 to 4, 6 and 7). In rounds 9 and 10 the Anthropic slot was answered by Claude Opus 5.5 (not independent; not counted) | `COUNCIL/EXP-U32-11407/round-*/SUMMARY.md` |

The `Models used:` line in `body.md`: "Models used: finding by Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Carbon, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5 and Claude Fable 5.2." Claude Fable 5.2 isn't in the review step: as a council critic it returned no critique in any round. No Gemini model wrote any part of the body or the proof README.

## Council

| Round | Kind | Critics with a usable answer | Blocking points | Result |
|---|---|---|---|---|
| 1 | plan | Gemini 4 Neon, Gemini 4 Carbon | 9 | blocking |
| 2 | prose | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | 12 | blocking |
| 3 | prose | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | 6 | blocking |
| 4 | prose | GPT 6.3 Astra, Gemini 4 Carbon | 2 | blocking |
| 5 | prose, arbiter | GPT 6.3 Astra, Gemini 4 Neon | 1 | blocking (split on one point) |
| 6 | prose, v6 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | 0 | clean |
| 7 | prose, v7 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | 2 (Astra; both outside the prose) | blocking |
| 8 | prose, v8 | Gemini 4 Neon (GPT 6.3 Astra and Gemini 4 Carbon empty during a host-wide fault of the critic runs) | 0 | incomplete |
| 9 | prose, v8 (repeat of round 8) | GPT 6.3 Astra, Gemini 4 Neon (the Anthropic slot answered by Claude Opus 5.5, not independent) | 0 | clean |
| 10 | prose, v9 (one related-issue sentence added) | GPT 6.3 Astra, Gemini 4 Neon (the Anthropic slot answered by Claude Opus 5.5, not independent) | 0 | clean (last round) |

Claude Fable 5.2 returned only an intent line in every round; each round's RESPONSES.md counts it as not done, as it does the empty answers (Gemini 4 Neon in round 4, Gemini 4 Carbon in round 5). Every point of every usable critique is answered in that round's `RESPONSES.md`; the decisions are at the end of `PLAN.md`.

Round 7's two blocking points, both accepted: the workaround check had not run the three published commands as written (`qubes-maintainer-review` 0b.9), and the model line didn't credit that check.

## Workaround check

The three workaround commands came over from the original body and had no recorded run.

1. Claude Opus 5.5, 19:23 to 19:27Z, on perf2bm (bare-metal Qubes OS 4.3.2 dom0, boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da; a KSM-free host by the lab rules, not checked by me): dracut built four images into a temporary directory with `--confdir`, without writing `/boot` or `/etc`. One pair used the host's config (a lab file with `hostonly="no"`), the other the default config (hostonly). In each pair only the image built with the workaround's config line contains `etc/lvm/devices/system.devices`, byte-identical to the host's file.
2. Claude Fable 5.2, 20:00 to 20:02Z, the commands exactly as published (extracted from body.md), as the dom0 user, on the standing lab dom0 on aws4 (ssh alias `aws4-lab-dom0`, boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a; a Qubes OS 4.3.2 KVM guest on the KVM host of run 1, KSM on there). Packages: `qubes-core-dom0-linux-4.3.26-1`, `dracut-103-4`, `lvm2-2.03.25-4`, kernel 6.18.66-2; default dracut config (hostonly), three installed kernels. `tee` wrote the config line; `sudo dracut -f --regenerate-all` exited 0 after 83 s; `sudo lsinitrd | grep system.devices` printed `-rw-------   1 root     root          363 Aug 21  2025 etc/lvm/devices/system.devices` (before: nothing, exit code 1). Afterwards each of the three images had the file and still 406 kernel modules, the copy in the image of the running kernel was identical to the file in `/etc`, and no other file in `/boot` had a new sha256.

The second run ran under `flock /root/e2e/LOCK` with START and END lines in that dom0's `SWAP.log`. Its script copied the three images first and restored them afterwards. Checked again from outside: the same sha256 sums and mtimes as before, `/etc/dracut.conf.d` empty, `rpm -V qubes-core-dom0-linux dracut` clean, lock free. The lane's directories on the three lab dom0s that the queue script had prepared (aws3, aws4, e2e1 lab2) are removed, as are the temporary files on perf2bm.

Not done: a boot with a card after the workaround commands. Both KVM hosts answered `CAPACITY WAIT` (5 of 5 private labs), and a standing lab can't be rebooted for it. The proof README says so; its hostonly arms show what the same file does at boot.

## Style check answers

- `body.md` v9: 0 FAIL, 1 WARN. S6 on the `Models used:` line: D2.1 fixes its format as one line naming every step and model, so it stays one sentence. INFO notes: S3 on "been inserted" (whether a card was inserted matters, not who did it); W7 on "It stops the boot" (the antecedent is the service named in the previous sentence).
- The first v6 draft had one FAIL (security-grounds: "what they control"). v5 had passed only through an incidental "writing" in the scope sentence. The grounds now say it directly: "The qube controls the contents of ...".
- Proof README, run with `--repo faycalbaklouti/qubes-os-security-lab` because it is published in our tracker: 0 FAIL, 2 WARN, both W11. The reader line keeps the QEMU device name, PCI class and ID, which a reader compares with their own hardware. The path-mapping line has to name the placeholders it maps. Without `--repo` the checker assumes a QubesOS post and asks for `Written with AI assistance.` last; 3 of 304 published tracker proof READMEs end that way, and this one carries its `Models used:` line instead.
- Proof README, `render_md.py --check`: 0 errors, 0 warnings (the four plain-output blocks are now marked `text`). The new section was looked at as rendered, at desktop and phone width.

## Proof folder (publish before the edit)

`proof-for-publish/QubesOS__qubes-issues__11407-sd-card/`: 49 files, 1.4 MB; every sha256 sum is identical on aws2 and on the lab host. Built in attempt 1 from EXP-U32's folder and EXP-U32-ver's raw logs. It covers run 1 (stock, #255 hostonly, stock restored), run 2 (empty slot during the rebuild, no-hostonly image with its failed first attempt, hostonly devices file), the qube write run, the Anti Evil Maid source with permalinks, the workaround commands, the environment and what isn't covered. The README was written by Claude Opus 5.5; Claude Fable 5.2 added the "Workaround" section, one line each in the script list and under "Not covered", the `text` marks on four code blocks, and updated its `Models used:` line. New files in this session: `logs/workaround-commands.txt`, `scripts/workaround-check.sh`, `scripts/workaround-commands.txt`. Scrub scan: no IP addresses, host names, lab paths or lane names; the test programs' own `U32-` and `U32VER-` markers stay verbatim, as in the screenshots.

## Fix status (#255)

REV-255-FABLE resumed at 19:10Z and had no STATUS at 20:09Z; its queue item (`REV-255-UKI-revision`) is still held. Its draft copies the devices file into hostonly images and, for no-hostonly images, creates one at boot from the LUKS devices on the kernel command line; its commit says `Fixes QubesOS/qubes-issues#11407`. The issue claims neither design detail: it says #255 proposes a fix and what the tested hostonly copy did with the card, which holds for the current head and for that draft.

## Not done, and why

- No combined run in which a qube writes the card and dom0 then boots that card. The brief asks for a rewrite from verified facts; the body says so ("I didn't boot a card written that way").
- Real hardware, the signed UKI image itself and Anti Evil Maid weren't tested; the body says so.
- No boot with a card after the workaround commands (see "Workaround check").

## Follow-up for the orchestrator (not this lane's to fix)

`e2e1-lab3-dom0` (boot_id 33e4926b-c98c-44f0-89a8-6bf69224af8b) carries `qubes-core-dom0-linux-4.4.1-1.stock.a2ff2c3b2864.fc41`, an unsigned lane build of `main` installed on 12 Dec 11:45Z, with unsatisfied dependencies in `rpm -V` and no entry in its `SWAP.log`. The lab is otherwise idle (no log entry since 12 Dec 13:33Z; a qube `e2e-k1b-gh` is running). I didn't use or change it; a lane that expects the stock 4.3.26-1 there would get wrong results.

## Duplicate check

Checked at 22:45Z. #11407 is our own open issue: 0 comments, body unchanged since filing, no timeline event since the labels of 13 Dec; its only linked PR is our #255 (open, head 696df560). `docs/submissions.md` (as of 21:48Z) lists #11407 once and nothing else for this bug. JUDGE-QUEUE has no other plan for #11407: the held `EXP-U32-ver-11407-sd-card` is superseded by this lane, the held `REV-255-UKI-revision` targets #255, and `EXP-U25-upgrade-devices-file` only names #11407 as related. A GitHub search found no other issue, ours or anyone's, about dom0 booting a volume group from an SD card; the hits for "SD card initramfs" are about other things (#3794 AEM and BadUSB, #2712 LUKS with YubiKey). #2055 is the maintainers' open design issue about card readers in dom0, linked from the body; we have never commented there and post nothing on it.
