# Responses to council round 5 (prose, arbiter round), FINDINGS-EXP-U35

Author of these responses and of the revision: Claude Opus 5.5 (session of 15 December from 13:39 UTC, `PI_MODEL=claude-opus-5-5`), the model the writer gate has put this lane on since 11:10 UTC (`family.note`).

## The round record

council.py recorded round 5 as incomplete. GPT 6.3 Astra failed at startup after 11 s (`openai_gpt-6.3-astra.md` is 1 byte), Gemini 4 Carbon timed out after 900 s with only its routing line, and Gemini 4 Neon answered with no blocking point. The earlier session ran the Astra critic again on the same `PROMPT.md` with `work/critic_retry.py` at 12:18 UTC. It answered as `gpt-6.3-astra` with 2 blocking points (`openai_gpt-6.3-astra-retry.md`). Both critiques are answered below. Round 6 judges the revised patch with the normal council run, so no decision rests on the retry alone.

## GPT 6.3 Astra (retry)

Blocking:

1. The lead-in of "Am I affected?" made three positive check results necessary. Fixed. It now reads: "On another Linux host that runs virtual machines, you are affected when the [three conditions](#on-what-grounds-this-is-a-security-issue) hold for a guest you don't trust. The checks below look for each condition. A check that finds nothing doesn't always rule its condition out. Checks 1 and 3 say what they can miss." The notes it points to were already on the page: check 1 names a Flatpak or Snap copy that `ldconfig` doesn't list, and check 3 names a `-readconfig` file that `ps` doesn't show. The anchor resolves (render check, 0 errors).
2. "all cases on all trees" in the file list of the finding 7 record. Fixed: "`logs/harness-run.log`: the case matrix on five builds, the leak check including the earlier draft, and the `strace` extracts." In `harness-run.log`, lines 4 to 9 name six trees. The case matrix (lines 17 to 81) runs main, patched, reverted, 1.3.0 and 1.3.0-patched. The leak check (lines 84 to 96) runs main, patched, draft-no-free and 1.3.0-patched.

Non-blocking:

- Astra 1, Neon 1, Neon 2, Neon 4, Neon 5 and Carbon 2 (device coverage), marked resolved: kept as they are.
- Astra 3, KSM: done. The qualification now stands just before the excerpt with the RSS values: "KSM was on during these runs, and the growth was not measured with KSM off. So the RSS values below show only that memory grows." The setup keeps "The runs took place on a build host with KSM on." The raw values stay.
- Neon 3 and Carbon 1, exit status 123: done in the exposure record, where the runs are described: "Those three runs exited with status 123. `xargs` returns that status when `grep` finds no match, so the printed count is the result to read." `library-check-one-line.log` has `(exit 123)` on lines 7, 20 and 26, for the libraries with a count of 0 on the Ubuntu host, in Fedora 45 and in Debian sid. It has `(exit 0)` on lines 10 and 15, for the container without a library and for Arch. The advisory keeps only the count, which is what a reader sees in a terminal.
- Astra non-blocking 9, review labels: kept out, as both critics advise.
- Advisory placement and ordering, audit coverage and priorities: kept.
- W7, S6, T7, "would cover the rest of the window": fixed. "If the buffer is larger than its blob, its mapping would extend past the slot of the blob. For a blob at the end of the window, the mapping would reach past the window." The cross-family record wrote "mapped over the rest of the hostmem window" (line 28). The mapping covers the length of the buffer from the offset of the blob, which is what the new sentence claims, and no more.
- W7, T2, "Each build ran the test program": fixed. "The verification ran the test program, which makes the calls a VMM makes, and the 120-byte fuzzer input on four builds:". Lines 111 to 118 of the verification log run both on v-130, v-main, v-main-f05 and v-main-f05-rev.
- W8, T7, "without a visible effect": fixed, and the old claim was wrong. Line 22 of `harness-run.log` shows the 2^64-16 blob accepted on main with `unmap_rc=-1`, a failed unmap. The sentence is now "The unpatched builds accepted three other mismatches. The patch rejects all three:". The comparison stays in the log.
- T6, "This folder also tests the checks": fixed. "The checks of the advisory were also tested, on the host and in containers." This avoids a possessive on the document (W12).

Choice: the four fuzzer inputs stay unchanged, and findings 2 to 4 keep one shared folder, as Astra's CHOICE says.

## Gemini 4 Neon

Blocking: none.

Non-blocking:

1. Resolution audit of round 4: no change needed.
2. The lead-in of "Am I affected?": fixed with Astra blocking 1.
3. "all cases on all trees": fixed with Astra blocking 2.
4. S4 in the setup of the finding 7 record: fixed. "At 20:10 UTC on 14 December, main was at `00f0626f`, 12 commits later. None of them touched the DRM renderers, and the patch applied there". `heads-at-publication.log` gives the time on line 1 (`2026-12-14T20:10:42Z`), the count on line 13 ("12 commits since the audited commit in all") and `git apply --check` on line 19.
5. W7, unclear pronouns: fixed on all three pages. Advisory: "The tests ran on main `8b5ac358b3cb` with the patch, ...". Finding 5: "The fuzzing folder says how to restore the input ...". Package check: "Its log is [`logs/preview-packages-check.log`]".
6. S2, S3 and S9, heavy subjects and a passive: fixed. Exposure record: "The QEMU source at v11.0.0 shows that the option is off by default, and what it switches on." Fuzzing README: "In the logs, scripts and sources, generic labels replace host names, the working directory of the audit and its working name. This also changed ...", the form of the other proof READMEs. Audit page: "Open merge request [1651][mr1651] of the project already fixes it." Package check: "It also counts the names that start with `qubes-`, which shows that the parser reads the lists." and "At about 11:50 UTC, an earlier check covered ...". Finding 5: "Merge request [!1651](...) of the project already adds that check".
7. S6 on the model lines: kept, as advised. SUMMARY.md answers the WARN.

Choice: all three decisions kept, as Neon's CHOICE says.

## Gemini 4 Carbon

It timed out after 900 s, and its file holds only its routing line. There is nothing to answer.

## Size and base

| | Round 5 input | This revision |
|---|---|---|
| docs.patch sha256 | `8e2fe6e08ab018d4...` | `e738e10ca7faff30...` |
| Files | 238 | 238 |
| Lines starting with `+` | 16,301 | 16,301 |
| Tracker base | `d458e361` | `b0a401bc` |

A diff of the two patches, ignoring `index` lines, shows only the 18 sentences above, on 8 pages. The base moved because the tracker gained 9 commits: proof folders of other items, a refresh of `docs/submissions.md` and an ops sync. None of them touches a path of this patch. After the rebuild: 226 evidence files, 0 leftover identifiers and 0 digest mismatches. The style check found 0 FAIL, the render check 0 errors and 0 warnings, on all 11 pages. The apply test on a fresh clone gave rc 0, with all 238 files and their modes identical and all 12 hex inputs at their published digests.
