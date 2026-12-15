# Responses to council round 2 (prose), FINDINGS-EXP-U35

Author of these responses and of the revision: Claude Opus 5.5. It runs as the refusal fallback for Claude Fable 5.1, which the writer gate had chosen as the stand-in for Claude Fable 5.2 (`family.note`) and which declined this turn. Later in this turn the same model answered through another route (`ai-gateway-anthropic/claude-opus-5-5`).

Valid critiques: Gemini 4 Neon (7 blocking), Claude Opus 5.5 (2 blocking). GPT 6.3 Astra returned only an opening line, with none of the sections, and Gemini 4 Carbon didn't finish (no agent_end after 992 s). Every point of the two valid critiques is answered below. "Fixed" names the change and the evidence it rests on.

Size of the patch: round 2 had 234 files and 15,851 inserted lines. This revision has 236 files and 15,919 lines, built on the new tracker head 078ae753. The two new files are `map-function-origin.sh` and its log in the exposure folder, which back the first check of the advisory (Opus N6, Neon N3).

## Claude Opus 5.5

Blocking:

1. Incomplete and inconsistent model disclosure. Fixed. In the transcript of attempt 1, Claude Fable 5.2 wrote all 11 pages (19:59 to 20:42 UTC). Claude Opus 5.5, as the refusal fallback, edited nine of them (21:31 to 21:51 UTC), and this revision is also Opus 5.5's. GPT 6.3 Astra resumed the lane at 22:04 UTC and only read files. Every page now says `text by Claude Fable 5.2 and Claude Opus 5.5`. The exception is the folder README, whose prose Opus didn't change. Every page now has a review step with the critics of these pages (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5), and the finding 7 pages keep the reviewers of the fix lane as well. The line on the audit page is now the union of the lines on every page it summarizes, verification by Opus 5.5 and the analysis and test steps included. The finding, verification and patch steps keep the per-finding attribution measured from the finder transcript (cross-family review, model record table).
2. Two of the three checks could tell an affected reader they are safe. Fixed. The driver check now counts the render nodes whose device runs amdgpu (`cat /sys/class/drm/renderD*/device/uevent 2>/dev/null | grep -c '^DRIVER=amdgpu$'`). A built-in driver counts, and a loaded driver with no AMD GPU doesn't, which is why I chose it over `ls -d /sys/bus/pci/drivers/amdgpu` (present whenever the driver is registered). The option check now counts every process that names `drm_native_context` in either form, and a second command shows the value. In v11.0.0 QEMU parses booleans with `qapi_bool_parse()` (on, yes, true, y), and the JSON form takes `true`. `vmm-option-check.sh` tested both forms with two stand-ins (0, 1, 2, 0), and its log is published. The reading of `0` is now "no running VM was started with it". The page still says that the driver check ran only on hosts without an AMD GPU. Two bare-metal Qubes hosts had only an ASPEED display adapter and no render node, so a host with an AMD GPU wasn't available.

Non-blocking:

1. Title and Rating claimed more than the test. Fixed, without the possessive on a program (W12): "A guest with an amdgpu native context can make virglrenderer unmap or overwrite memory next to its GPU buffers". Rating: "memory corruption in the process that runs virglrenderer, an opt-in precondition, shown in a test program with a mocked GPU". The file name stays, since the task forbids renames.
2. "few hosts". Fixed: "The setup it needs is off by default in QEMU, and the Fedora and Debian packages that were checked don't have the affected code."
3. Text about the text. Fixed: both sentences deleted.
4. "This reading of QEMU's code was not run". Fixed: "From the QEMU source, not run:".
5. Blob and hostmem. Checked and added. `virtio_gpu_device_realize()` in v11.0.0 (`hw/display/virtio-gpu.c`) refuses `drm_native_context` without both ("drm requires enabled blob and hostmem options"). The third precondition now says that QEMU accepts the property only together with blob support and a hostmem size.
6. readelf doesn't test "1.3.0 or later". Fixed with a direct test instead of a version step. The first check of the advisory now counts `DRM_AMDGPU_GEM_MMAP failed`, a message that only the map function with the bug has. `map-function-origin.log` shows that commit 471447c8, the one the `Fixes:` line of the patch names, added the message. It also shows that the message is absent just before that commit, that only 1.3.0 contains the commit, and that the file is compiled, and `libdrm_amdgpu` linked, only with the amdgpu renderer. The `print()` macro of the renderer always calls the logging function, because its other branch is `#if 0`, so no build drops the string. A `1` therefore means 1.3.0 or later with the renderer. readelf stays as the second test in the exposure record, with the same result on all four packages.
7. Revert arm on 1.3.0. Fixed: "It was tested on main `8b5ac358b3cb` with the patch, without it and with it reverted, and on 1.3.0 with and without it."
8. No link for the quoted title. Fixed: link to commit 9368c896 (HTTP 200 checked). The merge request number isn't added, because only a lane record names it.
9. "How it was found and checked" repeats the audit page. Fixed: "How it was found" is now two sentences and a link to the section "What the later passes changed". The render check confirms the anchor.
10. "downgraded" paragraph. Fixed: deleted. The word now appears nowhere in the pages. The last sentence of "What the later passes changed" stays, because it says something the deleted paragraph didn't: no finding moved from security to bug.
11. Unclear subject. Fixed: "For Qubes OS code, this also follows the request of its maintainers that bugs found by code analysis wait behind problems that users report", with the https archive link (HTTP 200; the page has the quoted request).
12. "I". Fixed on every page: "These runs were not repeated for this page.", "The commit list ran on 14 December 2026 at 20:36 UTC.", "For this page the inputs were restored and their digests checked."
13. "GUI domain". Fixed with the glossary term "interface qube" (doc-style.md section 6: interface qube, not GuiVM or GUI domain). "GUI qube" isn't a glossary term.
14. "The check means what it says for two reasons." Fixed: the section was rewritten around the two tests. The sentence is now "`map-function-origin.log` shows why the first test finds the affected code."
15. `Assisted-by:` trailers against the model line. Fixed with one sentence in the file list of the proof README: the trailers name the models that took part in the finding and in the code, and the `Models used:` line says which did what. The commit itself stays as the tests built it (plan decision 8).

## Gemini 4 Neon

Blocking:

1. Model disclosure. Fixed, as Opus blocking 1.
2. Wrong digest for `logs/verification-run.log`. In the round-2 patch the digest matched the applied file. The apply test on a fresh clone recorded `f7fbaf40...` for both copies (`work/at.sha`), so `32e5f88d...` probably comes from extracting the file from the patch text. The scrub fix of point 3 changes the file anyway. Both READMEs now give `dd0ae60b11b69176...`, and `build_proofs.py` now checks every digest that a README gives for one of its logs and stops the build on a mismatch.
3. `(/srv/` left at the end of a cut line. Fixed. A new scrub rule replaces a cut-off `/srv` at the end of a line with `<work>`, and the leftover scan now matches any `/srv`. There are 0 hits in the pages and logs, and the build stops on any leftover.
4. Pointers that claim the fuzzing README explains how target 2 was built. Fixed. Neither README claims that any more. The fuzzing README now says that the build commands of target 2 were not kept. It names the closest recipe, `harness/run-harness.sh` in the blob size folder, which ran as written, with its two differences (amdgpu only, larger mock files). It also says that the inputs were not replayed with it. The 1.3.0 README adds the build option the i915 input needs, `-Ddrm-renderers=i915-experimental` (`meson_options.txt` at 1.3.0).
5. Heads recorded three times. Fixed on both pages: the five QubesOS branches at 06:38, 09:49 and 13:44 UTC, rutabaga_gfx and virglrenderer at 13:44 UTC, and all seven again at 20:10 UTC. That is what the three recordings and the publication log contain.
6. Triage counts and the B3 cause without a published record. Fixed by narrowing the claims to the published files. B3: the row says what `logs/final-campaign-replays.log` shows, a crash on the empty input that runs clean when replayed alone. It gives the cause as probable, from the published harness source: the socket name has the process ID, and a failed bind stops the harness. C0: the per-cause split is gone. Each C0 row says where the cause showed (main, 1.3.0, i915), and the total of 12 stays from `campaigns.json`. The 52-crash figure is gone. The row links the 1.3.0 log, which says why a later run saved each input first. "The lists per campaign" now names the campaigns that have lists and the logs that replay the others. Every remaining count was checked against the bucket files and the replay log: A1 1,277 + 325 + 8 = 1,610 crashes, A2 769 + 225 + 2 + 30 = 1,026, A2 timeouts 37 + 7 + 6 + 4 = 54, B1 11 + 19 = 30, C1 15 + 6 = 21.
7. Revert arm on 1.3.0. Fixed, as Opus non-blocking 7.

Non-blocking:

1. "Both logs". Fixed: the two file names.
2. panthor. Both pages now say "the msm, asahi and panfrost renderers, and panthor on main". The panthor renderer doesn't exist in 1.3.0: `src/drm` at `ca50e008` has no panthor directory, and its `meson_options.txt` doesn't offer it. The header of the published `fuzz_drm.c` lists panthor among the compiled renderers.
3. Version gap. Fixed, as Opus non-blocking 6.
4. Openings with a frame. Fixed on the three READMEs: the main clause now comes first, and the date or build moves to the end or into the subject.
5. Text about the text. Fixed in the advisory and in the exposure README.
6. Possessives on programs and files. Fixed for every one quoted, and for others of the same kind on those pages: the server, the mock, a real compositor, Rust, libFuzzer, the log, the folder, the QEMU source.
7. Heavy subjects and the shifting "It". Fixed. The opening of the advisory now has a 7-word subject, then "The guest can ..." and "This was shown ...". The merge request sentence and the fuzzer sentence are split. The sentences of the no-preview and blob size READMEs are recast.
8. British spellings. Fixed: initialized, organization, modeled, minimized. The logs keep their own text.
9. Wording. Fixed. "from about 4.5 MB to about 3 GB in 4 seconds" comes from the verification log (4564 KiB to 3053656 KiB). "interface qube" replaces GUI domain. "were removed before publication" is what the scrub of the fix lane did, by design (`make_traces.py` removes the host, boot ID, KSM and kernel fields). The heads files are named as `logs/heads-*.txt`, one identifier instead of three (W11).
10. Review step on every page. Fixed, as Opus blocking 1.

## Gates run on this revision

- Rebuild from the raw records: 224 evidence files and 11 pages, 0 leftover identifiers, 0 digest mismatches.
- Style check on all 11 pages (`--kind issue`, `--sec` on the advisory): 0 FAIL. The remaining warnings are S6 on each `Models used:` line, because the disclosure rule wants every model in one line.
- Render check on all 11 pages: 0 errors, 0 warnings. The phone-width check finds 0 tables that scroll sideways. Advisory and fuzzing table screenshots were checked on desktop and phone, light and dark.
- Apply test: the patch applies to a fresh clone of the tracker at 078ae753. All 236 files and modes are identical to the build, and all 12 hex inputs restore to their published digests.
- Identifier scan of the patch: 0 IP addresses, instance IDs, secrets or internal lab words. The remaining hits are the same ones accepted in round 2: a kernel flavour string in `uname` output, links to the prescribed audit page name, dom0 paths in a test script, and the `Assisted-by:` trailers of the fix commit.
