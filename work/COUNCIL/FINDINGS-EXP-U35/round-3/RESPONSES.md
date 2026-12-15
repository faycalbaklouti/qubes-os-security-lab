# Responses to council round 3 (prose), FINDINGS-EXP-U35

Author of these responses and of the revision: Claude Opus 5.5 (through the ai-gateway route), the refusal fallback for Claude Fable 5.1, which stands in for Claude Fable 5.2. The critic Claude Opus 5.5 is the same model as the author, as it says itself, so the independent critiques are those of GPT 6.3 Astra and Gemini 4 Neon. Every point is answered. "Fixed" names the change and its evidence.

## GPT 6.3 Astra

Blocking:

1. Four hex inputs encode the working name. Rejected in part, with the reason; the record is corrected. The four inputs are the reproducers of findings 2, 3 and 4 and of one crash class of the earlier patch (`t1-rutabaga-cmdsize0-hang`, `t1-rutabaga-empty-ring`, `t1-rutabaga-reinit-hang`, `t1-unmap-unwrap-none`). They carry `exp-u35` as the debug name of a GPU context, because the seed script gave every context that name (`mkseeds.py`, `name=b"exp-u35"` before the scrub). Holding them back would remove the inputs that reproduce three findings. Changing the seven bytes would make the inputs differ from the ones the logs name by their sha256 (`replay-stock-vs-fixed.log`). The string is also not internal: the task fixed `docs/audits/exp-u35-2026-12-14.md` as the name of the audit page, so `exp-u35` is the public name of this audit. The README now says so plainly: "Four of them still contain that context name, `exp-u35`, which is also the name of the audit notes page." The scan report in the review guide and in SUMMARY.md now names this hit. It was missing because the scan reads the dumps as hex.
2. Verification coverage overstated. Fixed: "A verification pass repeated the tests on fresh builds from fresh clones. Each proof folder lists the builds it compared and whether a fix was reverted."
3. Claims of universal absence. Fixed. The audit page now says "The Qubes OS repositories checked on 14 December 2026 didn't ship any of it, and its published parts can't run together." Its section is renamed "Where the code stands in Qubes OS", and its first sentence is dated. "no build of it exists that runs there" is now "its published parts can't run together". The package README only concludes "So the findings of the audit are stated against source code and test programs." The finding 1 page gives the threat-model reason instead of the release status (Opus non-blocking 9).
4. The fuzzing inventory promised more than the files hold. Fixed. `triage/` is now described as "the figures of every campaign and the cause lists of A1, A2 and B1". The entry for the replay log says which three inputs have their own logs and where: it has nine headings for eleven inputs, and one heading is marked superseded. The opening no longer says that every artifact was replayed ("Their crashes and timeouts came from the causes in the table below"), and the records table of the audit page says "the causes of their artifacts". The B3 row already gives its cause as probable.
5. The memory rate reads as a general result. Fixed by scope, keeping the measured numbers (W8). The opening of the rutabaga_gfx page now says "One of them also grows the memory of that process: in the test, from about 4.5 MB to about 3 GB in 4 seconds." "About 750 MB per second" is gone. The setup section already says that KSM was on, that the figures were not repeated with KSM off, and why page sharing can't produce this growth.

Non-blocking:

1. Heads. Fixed on both pages: "The five QubesOS branches had the same heads at all three recordings during the audit. rutabaga_gfx and virglrenderer were recorded once, at its end."
2. Opening of the audit page. Fixed: the result comes first, then the scope, then the state of the repositories. "The rest of what it checked held up" is gone.
3. Opening of the rutabaga_gfx page. Fixed: "Three guest command sequences can hang or stop the process that serves a rutabaga_gfx cross-domain context."
4. "No merge request or issue ... covered". Fixed: "none of the 65 open merge requests of the virglrenderer project added the missing size check. Searches of its merge requests and issues found no report of the problem."
5. "The first command", "the third command". Fixed: the three checks are numbered and named the library check, the driver check and the process check, and the test record lists them in that order. The driver check no longer shows an output that was never observed. It shows the command and says what a count above `0` means, and the test paragraph says that it printed `0` on hosts without an AMD GPU.
6. Folder README describes the writing. Fixed: both sentences deleted.
7. "minimised". Fixed.
8. Keep the advisory separate, keep the corrected and refuted findings, keep prototypes apart. Kept.

Choice: the layout stays, as in rounds 1 and 2.

## Claude Opus 5.5

Blocking:

1. "Six causes became findings". Fixed: "Seven of the causes became six findings of the audit." Finding 6 has two causes, and finding 1 didn't come from fuzzing.

Non-blocking:

1. One-line library check, and Flatpak or Snap. Fixed, and tested as written. `library-check-one-line.sh` printed `1` in an Arch container (1.3.0-2), `0` in a Fedora 45 container (1.3.0-2) and on the Ubuntu test host (1.0.0-1ubuntu2), and an error that names no file in a container without virglrenderer. The script and its log are published in the exposure folder, and the advisory explains all three outcomes. The Flatpak and Snap sentence uses "may", since it was not tested.
2. Number the conditions. Fixed, as Astra non-blocking 5.
3. "so" claims a cause. Fixed: "The guest controls two sizes that the renderer never compares. The memory it hits belongs to the VMM process on the host, outside the guest."
4. panthor in the Impact section. Fixed by scoping the sentence to main, where the verifier read all five renderers: "On main, the msm and asahi renderers refuse a blob whose size differs from its buffer, and the i915, panfrost and panthor renderers check theirs too."
5. "A false value, such as `off`". Fixed: "A value of `off` or `false`, or any other false value that QEMU accepts, means the option is off." QEMU also reads `no` and `n` as false (`qapi_bool_parse()`), so naming only two values would mislead.
6. "was not run". Fixed: "This comes from the QEMU source. QEMU wasn't run to confirm it."
7. The fix is not sent upstream. Rejected for this lane, with the reason. This lane has no credentials and may not post. The orchestrator holds the item (`JUDGE-QUEUE/held/EXP-U35-ver-virglrenderer-amdgpu-blob-size.md`): posting needs a gitlab.freedesktop.org account, and the user hasn't decided the channel. The task asks for publication in the tracker now, independent of what is sent upstream. SUMMARY.md lists the held fix as the open item for the orchestrator, and the advisory states the plain fact.
8. Prototypes and the patch in the model lines. Fixed: "prototype fixes by ..." on the audit page and "prototype fix by ..." or "prototype fixes by ..." on the pages of findings 1 to 5. "patch by Claude Opus 5.5" stays only for the reviewed patch of finding 7.
9. Reason for `bug:low` on finding 1. Fixed: "It isn't a security issue today because no guest can reach this code: the published frontend can't drive the server." The table row now says "Not a security issue while no guest can reach the code." The anchor was checked by the render check.
10. "minimised". Fixed.
11. "The current driver and option check". Fixed: the setup now dates each check.
12. Possessives on programs. Fixed everywhere: the server, virglrenderer, the frontend, the crate, the verification, the file, the option.
13. Heavy subject on the finding 1 page. Fixed: "`sglist_to_rutabaga_iovecs()` builds each pointer entry with this line".
14. Pull request sentence. Fixed: "Three pull requests, open on 14 December, wire the device into Qubes OS. They were listed but not reviewed:".
15. "The table is ordered by importance." Deleted.
16. "rutabaga" and "rutabaga_gfx". Fixed in the prose. File names and the literal search strings keep their own spelling.
17. "Both records". Fixed: "The head check and the merge request scan are linked from the exposure checks."
18. Independence of this critique. Agreed. SUMMARY.md and the review guide say so.

Choice: as above.

## Gemini 4 Neon

Gemini 4 Neon reviewed the patch of this round as it was sent, before the revision above. Several of its points were therefore fixed already. They are marked as such.

Blocking:

1. The process check misses long command lines when `COLUMNS` is exported. Reproduced and fixed. With procps-ng 4.0.4 and `COLUMNS=80` exported, `ps -eo args` cut a 3,115-byte stand-in command line, and the count was `0`. With `-ww` it was `1`. Both commands in the advisory now use `ps -ww`, and one sentence there says why. `vmm-option-check.sh` now ends with that long stand-in, run with and without `-ww` under `COLUMNS=80`. Its log is published, and the exposure README shows the result.
2. The setup of the exposure record named a 14 December option check and the host's `readelf`. Fixed. The setup now says that the package check ran on 14 December at 20:17 UTC with Podman 4.9.3, with `readelf` from the binutils package of each container. It also gives the time of each check that ran on 15 December.
3. Coverage of `logs/replay-stock-vs-fixed.log`. Fixed in the revision: "nine minimized inputs on the unchanged and on the fixed builds. Its heading for the empty ring input is marked as superseded, and `logs/empty-ring-replay.log` replays the input published here." The entry also names where the other two inputs are replayed. The checksums match: the blob size input published here is the 157-byte input of the blob size folder (`9fcaaf3d...`). The spelling is fixed too.
4. "Every such artifact runs clean with it". Fixed: "With it, the minimized input of each runs clean, and the fuzzing campaigns on builds with it didn't hit them again." That is what `replay-stock-vs-fixed.log` and the figures of B1, B2 and B3 in `campaigns.json` show.

Non-blocking:

1. The driver check showed an output that was never observed. Fixed in the revision: the block shows only the command, the text says what a count above `0` means, and the test paragraph now says "on a host", as the log records.
2. A claim about the logging macro that no log shows. Fixed: `map-function-origin.sh` now prints the `print()` macro block of 1.3.0 and the default of the renderer option, and its log is published. The README sentence now points at that output. The script also clones into a temporary directory and removes it at the end, unless an existing clone is given.
3. Verification wording and the 11:21 UTC time. The first is fixed in the revision (Astra blocking 2). The 1.3.0 page now says that the fence input was replayed at 11:04 UTC, and links that replay log, and that the unmap test ran at 11:21 UTC.
4. Possessives on programs. Fixed in the revision, and "The first report's own test program" is now "The test program of the first report".
5. Pronoun links in the lead of the advisory. Fixed: "The unmap and the overwrite were shown in a test program ...", followed by "The setup they need is off by default ...". Each sentence picks up the noun of the one before.
6. Heavy subjects. Fixed: the lead now starts "A malicious guest can corrupt ..., when the guest has an amdgpu native context." The other four are recast: "It is missing from the Fedora 45 package 1.3.0-2 and the Debian package 1.3.0-1.", "qubes-virtgpu-host is the GPU device server in development for Qubes OS.", "[Advisory 62] has two earlier sets of findings ...", and "Main has gained 12 commits since ...".
7. "several searches". Fixed: "8 searches over merge requests and 6 over issues", as the scan log records.

Choice: n/a.

## Size and gates of the revision

Round 3 judged 236 files and 15,919 lines. This revision has 238 files and 16,023 lines on the same base, 078ae753. The two new files are `library-check-one-line.sh` and its log, which test the one-line library check of the advisory as written (Opus non-blocking 1). After the revision: rebuild with 0 leftover identifiers and 0 digest mismatches; style check with 0 FAIL on all 11 pages, the only warnings being S6 on the `Models used:` lines; render check with 0 errors and 0 warnings; no table that scrolls at phone width; the apply test identical for all 238 files and modes, with every hex input restoring to its digest; and an identifier scan with the same accepted hits as before, plus the context name in the fuzzing README (Astra blocking 1).
