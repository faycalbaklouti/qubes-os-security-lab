# RESPONSES: RESUBMIT-ISSUES-qi-1-11348, round 2

Author of this revision and of these answers: anthropic/claude-fable-5-2 (the session's refusal fallback for this turn; it was the Anthropic critic of round 2). The draft and the round-1 revision are by anthropic/claude-opus-5-5. Round 3 therefore runs with the author flag set to Claude Fable 5.2, so Claude Opus 5.5 is the Anthropic critic.

Round 2 had three valid critiques and one blocking point.

Checked for this revision, in the lab host's clone of qubes-core-admin (fetched 14 Dec, `origin/main` at a9419362):

- a91f44d4 (`release4.3`) ends with "(cherry picked from commit d4eaffe9f11280de2e3798c319c15a1c2a2cf8f0)". d4eaffe9 is the same revert and is on `origin/main`. Its message: "This introduces an issue with named disposables being removed - worse than the original issue."
- 4a97c1bf "Skip cleanup of named disposables" has d4eaffe9 as an ancestor and came to `main` with the merge of pr/867 (42db3060, 22 Sep 2026). Its diff changes the failed-start path of `DispVM.start()` so that a disposable with `auto_cleanup` is deleted again, and only that kind.
- 4a97c1bf is on `main` only. `release4.3` got it as 3b2dcc1b through QubesOS/qubes-core-admin#1005 (merge 8c29e525, 12 Dec 2026), and tag v4.3.55 contains that merge.
- The issue snapshot shows a cross-reference from QubesOS/updates-status#7106 and the label `r4.3-host-cur-test`.

## anthropic/claude-fable-5-2

B1. "On `main`, the cleanup stays and skips only named disposables" is false: `main` had the revert too, and #867 put the cleanup back. Accepted; the round-1 check looked only at the cherry-picked hash. New text: "Commit a91f44d on `release4.3` reverted the cleanup on failed start, because that cleanup also removed named disposables (#11042). On `main`, QubesOS/qubes-core-admin#867 later brought it back for unnamed disposables only, and `release4.3` didn't get that change."

N1. The summary's "A disposable" covers named disposables, which must stay. Accepted, on the new evidence (the glossary's definition, #11042 as P: blocker, the wording of #1005): "An unnamed disposable stays in the qube list as a halted qube when it fails to start, for example because there isn't enough memory." This reverses round-1 Gemini N4 for that one word; the rest of the body still says "disposable" where the kind is clear from the sentence before.

N2. "none of them exists in LVM" includes the kernel volume, which is not an LVM volume. Accepted together with N3 and N4: the paragraph is now one sentence, "The leftover I checked has no logical volume in LVM, only an entry in `qubes.xml` and an empty directory under `/var/lib/qubes/appvms`." The fold shows the `auto_cleanup` value and the `qvm-volume list` output. The proof README's sentence is fixed too: "`qvm-volume list` still listed its private, root and volatile volumes, but `lvs` found none of them, and its directory was empty."

N3. "One of them, checked in the trace," is run narration inside a behaviour sentence. Accepted (see N2).

N4. Actual is long for what a maintainer still needs. Accepted (see N2).

N5. Backticks on `qubes-core-dom0` in the Fix line. Accepted.

N6. `TRACKER_SHA` must not be posted. No text change: the judge publishes the proof folder, replaces the token, and checks that the URL opens logged out and that no token is left.

N7. "title first written by" suggests a later rewrite. Kept: the attribution record has an edit of "the body or title" by another session on 12 Dec, and this is the form the lane's other bodies use (#11318's final text among them).

N8. The title (prefix, length, written by a Gemini model). Left as it is, as the critic says: the brief allows a title change only with a kind change, and the model line names its author.

N9. Cause paragraph against a pure pointer. Kept, with the two corrected sentences.

N10. Decisions that stand. No change.

## ai-gateway/gemini/gemini-4-neon

N1. `qubes-core-dom0` without backticks in the Fix line. Accepted (see Fable N5).

N2. "checked in the trace" and "as at the end of the trace" point at the fold from the visible text. Accepted: the first is gone (Fable N2), and the workaround now reads "Workaround: remove each leftover by name, for example `qvm-remove -f disp4899`."

N3. The kernel volume. Accepted (see Fable N2).

N4. "4.3.55" is not on the PR page, and the raw-log link is hidden in the fold. Accepted: "Fix: QubesOS/qubes-core-admin#1005, merged into `release4.3` and included in `qubes-core-dom0` 4.3.55 (QubesOS/updates-status#7106)." The raw-log line now stands after the fold, before the model line.

## openai/gpt-6.3-astra

N1. The volume sentence goes past the `lvs` check. Accepted (see Fable N2).

N2. The workaround could be read as "remove every halted disposable", and the listing has a halted named one. Accepted: the workaround names one leftover from the output above as its example (see Gemini N2).

N3 to N6 (title and priority, reproduction and evidence, cause and limits, disclosure). No change. Claude Fable 5.2 returned a review in round 2, so it stays in the review list; the text credit now names both writers: "text by Claude Opus 5.5 and Claude Fable 5.2 (title first written by Gemini 4 Carbon)."

## Mechanical checks

`style-check --kind issue` on `body.md`: exit 0, one WARN (S6 on the fixed-form `Models used:` line). [low] S3 on "are removed" kept: the disposables are the topic of Expected. The fold is byte-identical to `fold-4.3.53.txt` and to the proof folder's `run.txt`. Proof README: exit 0, 0 warnings.
