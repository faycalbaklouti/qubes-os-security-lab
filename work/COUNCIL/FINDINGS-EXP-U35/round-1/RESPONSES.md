# Responses to council round 1 (plan), FINDINGS-EXP-U35

Author: Claude Fable 5.2. Critics: GPT 6.3 Astra (5 blocking), Gemini 4 Neon (6 blocking), Claude Opus 5.5 (2 blocking). Every point is answered. "Accepted" names the change.

## GPT 6.3 Astra

Blocking:
1. Harness result and QEMU source review conflated ("memory corruption in the VMM process"). Accepted. The advisory says what the test showed (memory corruption in the test process that calls the library the way a VMM does) and, in a separate sentence, that QEMU's code was read and QEMU was not run and no AMD GPU was used. Attacker, boundary, precondition and the observed result stand together in the opening.
2. Package check presented as an exposure check; no workaround, no verification. Accepted. The check is split: "Is the amdgpu renderer in my virglrenderer build?" (build support) and "Is a VM running with the option?" (running configuration), each with what its result establishes. Workaround and a way to confirm it are planned (leave the option off or use a build without the renderer; the same two commands confirm it). Their test scope is stated: the commands were run (packages of four distribution releases, a stand-in process for the option check); the option's effect in QEMU is from its source.
3. "Two leads without a verdict" would be published. Accepted. No leads section. The audit page states coverage limits only (the upstream project the server is forked from was not audited; the ARM backends were compiled but not run). Both leads go into SUMMARY.md for a follow-up.
4. Prototype patches "byte for byte" with unresolved provenance. Accepted. They move to a folder named `prototype-fix/`, apart from the reviewed patch of finding 7 in `patch/`. Each README says these are the commits the test built, kept as they were, that a patch for upstream would be written and tested again, and each `Models used:` line names who wrote the prototype. They are not modified (see Opus, non-blocking 7).
5. Council only on the Markdown part. Accepted. Later rounds get the combined docs.patch, with an index of the pages and of the evidence behind each claim as context. The plan now lists the gates: render at desktop and phone width with `--check`, style-check on every page (with `--sec` on the advisory), a scan of every non-Markdown file, digest checks of the hex dumps, and applying the patch to a fresh clone.

Non-blocking:
1. "the later, stricter verdict wins". Accepted: the page uses the correction where the evidence contradicts the first report, and a section lists what changed and why.
2. "no configuration can run the code". Accepted: "The published frontend and server cannot run together. The Xen grant test ran the server's renderer on its own." The two live runs are reported separately.
3. Findings 3 and 4 in one row. Accepted: separate rows, and the page says that a repeated identical INIT fails cleanly and that the reported leak was refuted.
4. Second duplicate hidden. Accepted: finding 6 is a packaging note whose bugs are fixed upstream, and the dropped item gets its own row with MR 1651.
5. Next free number, existing indexes left alone. Accepted: checked against the tracker head right before the patch is made.
6. Internal workflow in the fix state. Accepted: "The fix has not been sent to the virglrenderer project yet." No account or channel discussion.
7. Revision identity of the finding 7 proof. Accepted: the README names main 8b5ac358, commit 3e917e43 and tree 798e8e38, and says the audit itself ran on 9dd17211. Other pages link only files that exist in both versions of the folder; SUMMARY.md tells the publisher about the shared name.
8. One canonical copy of shared logs. Partly accepted. Folders stay self-contained, because the proof publisher copies and replaces whole folders. Two logs are therefore copied (one into three folders, one into two). Each README gives the sha256 of a copied log and names the other folders, and the build script copies all of them from one source file.
9. "Nothing else changes". Accepted: READMEs name the categories that were replaced, not the original strings. The whole output is scanned, and the hex dumps are checked against the digests in the original logs.
10. Attribution from transcripts, fallbacks included. Accepted.
11. "a long list of clean checks". Accepted: the section opens with what the checks found and their limits, then the list.

Choice (one folder for findings 2 to 4, separate folders for 5 and 6): taken.

## Gemini 4 Neon

Blocking:
1. Advisory lacks workaround, verify command and the opening structure. Accepted: order is not-affected verdict for Qubes OS and the four grounds, impact, check, workaround, verification, fix state. No code identifier before the grounds.
2. `ldd` check unsound and incomplete. Accepted. The check reads the library's own `NEEDED` entries (`readelf -d`), with the command that finds the library path. It is paired with the version (the size mismatch exists from 1.3.0, where 471447c8 landed) and with the VMM option and AMD driver checks. The record names the exact releases checked (Arch 1.3.0-2, Fedora 45 1.3.0-2, Debian sid 1.3.0-1, Debian 13 1.1.0-2, which predates 1.3.0). Re-run with `readelf`: 1, 0, 0, 0, and a string that only the renderer's map function has agrees.
3. Scrub map misses identifiers; README would re-leak them. Accepted. Added rules for the verifier's copy directory, the underscore form of the working name in two function names, and truncated path fragments. The scan now also covers a bare host alias, any IPv4-looking token and `ip-N-N-N-N` names: 0 hits in 216 files. READMEs list categories only. `e4` stays in the logs, because it is the public name of a patch folder in this tracker (`patches/verified/expansion/e4-qubes-extra/`); prose refers to that patch by its link. Pages avoid the words the style check rejects.
4. Gates omitted; staging files; evidence mismatch for the fuzzer input. Accepted. Gates as in Astra 5. `traces.md` and `tested-paragraph.md` are not copied. The advisory and README state the fuzzer input result per build: it crashed 1.3.0 and ran clean on main 8b5ac358 in the final run, and it crashed main 9dd17211 in the two earlier runs, whose logs are linked separately.
5. Identical-bytes assumption for the new folder README. Accepted: dropped. The folder README has no list because index pages belong to the documentation lanes. Right before the patch is made, the clone is moved to the tracker head; if the folder exists by then, the README hunk is left out and the next free number is used. SUMMARY.md also carries a patch without that hunk.
6. Model authorship and prototype caveats. Accepted: finding 7's line credits Claude Opus 5.5 for the patch; finding 5's line credits Gemini 4 Carbon, Gemini 4 Neon and Claude Opus 5.5 for the prototype; the READMEs of findings 1 and 5 say the prototypes are test material with their original commit headers, to be written and tested again before any submission.

Non-blocking:
1. Review labels, finding 4's mechanism, finding 6's commits, finding 1's trigger. Accepted, all on the audit page.
2. Stale status of the fix. Accepted: patch, reviews, harness and CI runs are done; only sending is open. Internal terms stay out.
3. Why target 2 sits under the server's folder name; the dropped item in finding 5's README. Accepted.
4. Trailer lines in the folder README. Accepted; it goes through the style check like every page.
5. Same hex format as the fix folder. Rejected, with the reason: four inputs contain the audit's working name as a context debug name, and a plain hex dump (`xxd -p`) keeps the bytes exact without printing it. Each README gives its restore command, and `SHA256SUMS` lets a reader check the bytes (11 of 11 verified after restore).
6. Sentence faults in PLAN.md. Accepted for the pages: no clauses joined by semicolons, one parenthetical per sentence, plain words for the stock, fixed and reverted runs.

Choice: as above.

## Claude Opus 5.5

Blocking:
1. Advisory sections; a check with one precondition. Accepted (Astra 2, Gemini 1 and 2). Two commands with prompts and expected output; only all conditions together mean affected. The option check is `ps -eo args | grep -c '[d]rm_native_context=on'`, tested with a stand-in process (0, 1, 0), because matching by process name fails for names longer than 15 characters on some `ps` versions.
2. No rule for addresses, IP-shaped host names, instance IDs. Accepted: the rules existed in the script but not in the plan; the plan now names them, and the scan (see Gemini 3) is recorded in SUMMARY.md with its pattern list and "0 hits".

Non-blocking:
1. Base moved. Accepted: the clone is moved to the tracker head before the patch is made; BASE.txt records it.
2. "Downgraded" needs one sentence. Accepted.
3. Fix-state wording. Accepted (Astra 6).
4. Title names the effect, not a function. Accepted.
5. No audit ID in heading or text; numbering explained once. Accepted.
6. KSM per run. Accepted, in every README.
7. Strip the tool trailer from prototypes. Rejected, with the reason: the logs name these commits by hash, 547 patch files in the tracker carry the same trailer, and two critics ask that the test material stay unmodified. The READMEs say what the files are.
8. Logs may change on apply. Accepted: the patch is applied to a fresh clone and every file compared by sha256.
9. sha256 of copied logs. Accepted.
10. Mark the lanes' own proof folders as superseded. Accepted, in SUMMARY.md.
11. Leads, one sentence each. Resolved as Astra 3 asks (coverage limits only), because the review that raised the first lead said it needs a live run before anything is said publicly.
12. `sha256sum -c` for the inputs. Accepted.

Choice: as above.
