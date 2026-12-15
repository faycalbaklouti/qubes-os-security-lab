# Plan: publish the audit of the VirtIO-GPU device server and the Wayland guest stack in the tracker

Base: tracker 9ea408293bd89471c9e111aab08d9a2ab1bb94af. Writer: Claude Fable 5.2 (this lane). Nothing here is sent to another project; the output is a patch for our own tracker repository.

## Problem

The audit has seven findings, one dropped duplicate and a long list of clean checks. None of it is in the tracker. Three lanes produced it (finder, verifier, cross-family review) and they disagree in places; a fourth lane is preparing the upstream fix for the one security finding and has not finished.

## Verdicts the pages will carry (the later, stricter verdict wins; the page says where one was corrected)

| # | Finding | Verdict | Tag |
|---|---|---|---|
| 7 | virglrenderer amdgpu native context accepts a blob whose size differs from its GEM buffer | confirmed, security, upstream virglrenderer; Qubes OS not affected | sec:mid |
| 1 | qubes-virtgpu-host (Xen build) writes through grant mappings it has already dropped | confirmed bug; no security claim because no configuration can run the code | bug:low |
| 2 | rutabaga cross-domain: `cmd_size` 0 loops forever, can grow host memory | confirmed, denial of service only | bug:mid |
| 3, 4 | rutabaga cross-domain: empty ring panics; re-INIT then destroy hangs | confirmed, self-only; the finder's leak claim for 4 refuted | bug:low |
| 5 | virglrenderer amdgpu: NULL dereference before the shmem blob exists | confirmed, denial of service only | bug:low |
| 6 | virglrenderer 1.3.0 lacks two fixes that are on main | already fixed upstream; packaging note | bug:low |
| - | amdgpu `cs_submit` NULL context | duplicate of upstream MR 1651, dropped | - |

## Decisions

1. Pages. One advisory for finding 7. One audit notes page, `docs/audits/exp-u35-2026-12-14.md`, for everything else: scope with commits, how it was tested, the table of all findings, what the verification corrected, what was checked and found clean, what was not covered, two leads without a verdict. Options weighed for finding 1: an advisory in folder 02 (rejected: its verdict is `bug`, and the task puts non-security findings on the audit page), or the audit page with its own proof folder (chosen).
2. Advisory folder for finding 7: new `advisories/04-community-projects/`, file `01-MEDIUM-virglrenderer-amdgpu-gem-blob-size.md`, plus a short generic README for the folder (no list of advisories, so that lanes creating the folder at the same time can ship identical bytes). Folder 01 is out: Qubes OS ships none of the affected code. MEDIUM follows the `sec:mid` verdict: the effect is memory corruption in the VMM process, the precondition is opt-in and uncommon, the evidence is a harness with a mocked GPU.
3. The advisory says plainly that the fix has not been sent upstream (no account on the project's GitLab; the item is held until the user decides the channel) and publishes the patch and proof now, as the user's no-embargo rule and the held note ask. It names only QEMU as an affected VMM, with the precondition, as the cross-family review required; QEMU facts are marked as source reading (I re-read v11.0.0 and v10.2.0 at the cited lines).
4. "Am I affected?" for finding 7 is a command I tested on real packages: `ldd <libvirglrenderer> | grep libdrm_amdgpu`. Arch 1.3.0-2 links it; Fedora 45 1.3.0-2, Debian sid 1.3.0-1 and Debian 13 1.1.0-2 do not; the build files link that library only with the amdgpu renderer. The record goes into its own small proof folder.
5. Proof folders, self-contained, one per finding, raw files verbatim after the scrub:
   - `virgl__virglrenderer__amdgpu-gem-blob-size` (finding 7): the same name and the same raw files as the fix lane's folder (harness, logs of its final run, the patch), with my README that states the current state. Reason: the proof publisher replaces a folder of the same name, so a later publish of the fix lane's folder must find nothing of mine to lose; other pages link only files that exist in both versions.
   - `QubesOS__qubes-virtgpu-host__xen-grant-lifetime` (finding 1): bare-metal three-arm run (KSM off), nested run (KSM on), shim harness, unit tests, prototype patch.
   - `magma-gpu__rutabaga_gfx__cross-domain-guest-commands` (findings 2 to 4 in one folder: one harness, and every log holds all three).
   - `virgl__virglrenderer__amdgpu-shmem-null-deref` (finding 5 and the dropped duplicate) and `virgl__virglrenderer__1.3.0-missing-drm-fixes` (finding 6).
   - `QubesOS__qubes-virtgpu-host__fuzzing-2026-12-14` (both fuzz targets, triage buckets, replays), `QubesOS__qubes-virtgpu-host__no-preview-packages` (repository and dom0 package checks, recorded heads), `virgl__virglrenderer__amdgpu-renderer-in-distro-packages` (decision 4).
   A log that serves two folders is copied into both (a few kilobytes) rather than linked across folders.
6. Scrub, by script, the same map everywhere: the proof publisher's own list (host names to `lab host`, `bare-metal host 2`, `nested-lab dom0`), lane work directories to `<work>`, lane names in log headers to `virtgpu-audit`, per-lane qube names to role names (`granter`, `mapper`). Nothing else changes; each README lists the replacements. File names that carry a host name are renamed.
7. Fuzzer inputs are `.bin` files, which the tracker stores in Git LFS; a text patch can't carry them. They are published as `xxd` hex dumps with the `xxd -r` command and their sha256.
8. Prototype patches are published as the test material they are, byte for byte, and each README says that a patch for upstream would be written and tested again. The fix for finding 7 is the fix lane's patch, not the finder's prototype.
9. Every page ends with the `Models used:` line from the lanes' transcript records and `Written with AI assistance.`, as the tracker's recent proof pages do. No lane names, host names or model names elsewhere in the text.
10. Council: prose rounds on the Markdown part of the diff (the logs are evidence, not prose), with the verdict files and key logs as context.

## Open question for the critics

Is one folder for findings 2 to 4, and separate folders for 5 and 6, the layout a reader finds easiest, or should each finding have its own folder even where the logs are shared?


## Record after council round 1 (plan): blocking, 13 points, all answered in round-1/RESPONSES.md

The layout stays: all three critics chose one folder for findings 2 to 4 and separate folders for 5 and 6. Changes taken from the round:

1. The advisory's order is fixed: Qubes OS not affected and the four grounds first, then impact, the check, the workaround, how to confirm it, the fix state. It separates what the test showed (in a test process that calls the library as a VMM does) from what was read in QEMU's source.
2. The check is two tested commands with expected output: the library's own NEEDED entries (`readelf -d`) with the version, and the running VMs' command lines. Only all conditions together mean affected.
3. No leads section. The audit page states coverage limits; the two leads go to SUMMARY.md.
4. Prototype fixes live in `prototype-fix/`, unmodified, and are named as test material. The reviewed patch of finding 7 is the only file under `patch/`.
5. Scrub: more rules (the verifier's copy directory, the underscore form of the working name, truncated paths) and a stricter scan (bare host alias, any IPv4-looking token). READMEs name categories, not original strings.
6. Fuzzer inputs stay plain hex with a SHA256SUMS file.
7. Fix state reads "has not been sent to the virglrenderer project yet", without internal detail.
8. The clone moves to the tracker head before the patch is made. If `advisories/04-community-projects/` exists by then, its README hunk is dropped and the next free number is used.
9. Gates before delivery: render (desktop and phone, `--check`), style-check on every page (`--sec` on the advisory), scan of every non-Markdown file, digest check of the hex dumps, patch applied to a fresh clone and compared file by file.
10. Council rounds on the result get the combined docs.patch with an index of pages and evidence.

## Record after council round 2 (prose): blocking, 9 points, all answered in round-2/RESPONSES.md

Written by Claude Opus 5.5 (refusal fallback for Claude Fable 5.1, the stand-in for Fable 5.2). The layout and the verdicts stay. Changes:

1. Model lines: every model of every step, the audit page as the union of all pages, and a review step on every page.
2. The library check of the advisory counts a message that only the affected map function has. A new record, `map-function-origin.log`, ties it to 1.3.0 and to the amdgpu renderer. The driver and option checks now cover built-in drivers and the JSON form, and both forms were tested.
3. Every claim that went past the published logs was narrowed to what they show: heads, fuzzing triage, the revert arm, the build of target 2.
4. Scrub of a cut-off path, digests updated, and the build now fails on a wrong digest or a leftover identifier.
5. The patch was rebuilt on tracker head 078ae753 (236 files, 2 of them new evidence).

## Record after council round 3 (prose): blocking, 10 points, all answered in round-3/RESPONSES.md

Written by Claude Opus 5.5. The layout, the verdicts and the hex inputs stay. Changes:

1. The checks of the advisory are numbered and named. The library check is one line, tested as written on four systems (new record `library-check-one-line.log`). The process check uses `ps -ww`, after a test showed that an exported `COLUMNS` hid the option in a long command line.
2. Narrowed claims: the state of the code in Qubes OS, the verification arms, the fuzzing inventory, the cause count (seven causes, six findings), the memory figure, the replay of the crash classes of the earlier patch, and the heads.
3. Model lines: prototype fixes apart from the reviewed patch of finding 7.
4. Two points answered with a reason: the four inputs with the context name `exp-u35` stay unchanged, since their digests are in the logs and the name is the public name of the audit page; sending the fix for finding 7 is held by the orchestrator, not by this lane.
5. Patch: 238 files on base 078ae753.

## Record after council round 4 (prose): blocking, answered in round-4/RESPONSES.md

Written by Claude Opus 5.5, named as the author of the round, so the critics were GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2 (no sections, not counted), with Gemini 4 Carbon as the spare. The layout and the verdicts stay. Changes:

1. Every statement about Qubes OS names what was checked and when: the repositories checked on 14 December 2026 and the three dom0 systems.
2. The library check calls `/sbin/ldconfig`, reads every library that `ldconfig` lists and prints nothing when there is none. The old form failed for a normal user on Debian, whose `PATH` has no sbin directory, and its error read as "no library". The new form ran as written on the Ubuntu host and in four containers, Debian sid as a login user among them, and the record now logs the host system and package versions. The origin record also shows the `drm_err()` define.
3. Check results stay within what the checks see: a `0` of the library check speaks for that library, a `0` of the process check for the command lines that `ps` shows, and the workaround check describes the expected state instead of a count.
4. The memory growth of finding 2 is stated without figures. This reverses the round-3 answer: the workspace rules name RSS among the measurements that need a run without KSM, and none was made.
5. Dated facts are dated (newest release, heads), and claims were matched to the logs (five builds in the case matrix, three stand-ins, one host, Venus in the CI job, no unlogged Ubuntu or Podman version, verbatim result lines).
6. Wording: long subjects, pronoun links, possessives, `QubesOS` as the organization name, and the model lines (Opus 5.5 for text on the folder README, Gemini 4 Carbon in the review step of every page).
7. The QEMU precondition names the property on any GL VirtIO-GPU device, `virtio-vga-gl` included, after a check of the v11.0.0 source (Carbon). The process check says that `ps` doesn't show a `-readconfig` file.
8. Next: one arbiter round on the revision, as the council skill prescribes after four rounds. The patch applies to tracker head d458e361.

## Coordination with EXP-U43

The unfinished lane FINDINGS-EXP-U43 prepares the same folder `advisories/04-community-projects/`, with its own README and advisories numbered 01 to 03. At our base the folder doesn't exist, so this patch keeps number 01. Whichever patch is published second drops its README hunk and takes the next free numbers. SUMMARY.md gives the publisher the exact renames and links for that case.

## Record after council round 5 (prose, arbiter round): incomplete by count, answered in round-5/RESPONSES.md

Written by Claude Opus 5.5. Gemini 4 Neon found no blocking point. GPT 6.3 Astra failed at startup, and its rerun on the same prompt found 2. Gemini 4 Carbon timed out. Both critiques agree with the layout and with the three kept decisions: the four fuzzer inputs stay unchanged, findings 2 to 4 share one folder, and the review labels stay off the pages. The revision changes 18 sentences on 8 pages:

1. The lead-in of "Am I affected?" ties being affected to the three conditions and says that a check finding nothing doesn't always rule its condition out.
2. The QEMU paragraph claims only that the mapping extends past the slot of the blob.
3. Finding 7 record: the file list matches the log (five builds in the case matrix, the draft only in the leak check). The three other mismatches are "accepted", with no claim about their effect, because the 2^64-16 blob failed to unmap. The state of main is dated.
4. Exposure record: exit status 123 for a count of 0. The KSM qualification of finding 2 now stands before its excerpt.
5. Pronoun links and long subjects on five pages.
6. Next: round 6 on the revised patch, base b0a401bc.

## Record after council round 6 (prose): blocking, answered in round-6/RESPONSES.md

Written by Claude Opus 5.5. A first attempt is void: a gateway outage ended every critic on the host (round-6-attempt-1/STOPPED.md). In the rerun, Gemini 4 Neon found nothing to change ("ready"), and GPT 6.3 Astra found 1 blocking point. Gemini 4 Carbon timed out. The revision changes 3 sentences on 3 pages:

1. The second condition of the security grounds excludes a library with the fix, so "you are affected when the three conditions hold" is true.
2. The leak-check sentence of the finding 7 record names the two rejected blobs it covered.
3. The exposure record says where each check ran.
4. Next: round 7 on the revised patch, base 8c83b9b5.
