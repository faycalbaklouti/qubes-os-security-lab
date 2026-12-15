# RESPONSES: RESUBMIT-ISSUES-qi-1-11348, round 1

Author of the draft and of this revision: anthropic/claude-opus-5-5. Round 1 had three valid critiques; anthropic/claude-fable-5-2 returned no review (empty answer after 54 s), so it is not counted for round 1.

New evidence for this revision (run by Claude Opus 5.5 in this lane, 14 Dec 2026 21:20 UTC): the issue's steps, with the issue's own qube name `dvm-oom`, on a Qubes OS 4.3.2 dom0 with the stock `qubes-core-dom0-4.3.53-1.fc41`, run once from a script as the dom0 user while holding the lab's package-swap lock (no package change; every qube created was removed). Two `qvm-run -p --dispvm=dvm-oom true` calls printed `@dispvm:dvm-oom: Not enough memory to start domain 'disp4899'` (then `'disp3983'`), then a traceback from `qvm_run.py` `dispvm.cleanup()` -> `kill()` ending in `QubesVMNotStartedError: Domain is powered off`. `qvm-ls --class DispVM` then listed both as Halted. For `disp3983`: `auto_cleanup` True, one entry in `qubes.xml`, `qvm-volume list` shows kernel, private, root and volatile, `lvs` finds none of them, `/var/lib/qubes/appvms/disp3983` is empty. `qvm-remove -f` removed both. The complete transcript is the new fold (`fold-4.3.53.txt`; the host line is kept apart) and a proof folder for the tracker (`proof-for-publish/QubesOS__qubes-issues__11348__stock-4.3.53/`).

Checked in the lab host's clone of qubes-core-admin: a91f44d4 ("Revert 'Cleanup disposable on failed startup'", the revert of 148927e0) is on `release4.3` only; 4a97c1bf ("Skip cleanup of named disposables", merge 42db3060 of pr/867) is on `main`; the merge of QubesOS/qubes-core-admin#1005 (8c29e525) is in tag v4.3.55.

## openai/gpt-6.3-astra

B1. "but no volumes" is wrong: `qvm-volume list` shows four. Accepted: "`qvm-volume list` still shows its volumes, but none of them exists in LVM, and its directory under `/var/lib/qubes/appvms` is empty."

B2. The observed trace is missing, and "Full log" links to a README. Accepted: Actual shows the decisive lines (the error, the traceback's last line, the two Halted rows), and one fold carries the complete transcript of today's run, with a raw-log link to the new proof folder. The old proof's logs are not used: they carry lab qube names (`e2e-tr2a-*`) and a line naming the lab's lock file. The link contains the token `TRACKER_SHA` on purpose: the judge publishes the folder and replaces it with the tracker commit.

B3. "text by Claude Opus 5.5" leaves out the title's author. Accepted: "text by Claude Opus 5.5 (title first written by Gemini 4 Carbon)", the form the other issues of this lane use. "finding by an unknown model" stays unknown (see Gemini B4).

N1. Lead with the symptom. Accepted: "A disposable stays in the qube list as a halted qube when it fails to start, for example because there isn't enough memory."

N2. "until the next reboot" is not shown by the run. Accepted: removed. The summary says only what the run shows ("Each failed start leaves one more behind."), and the workaround is in Additional information.

N3. Numbered steps, `qvm-run` twice. Accepted: three numbered steps; step 2 runs `qvm-run` twice. Step 3 is the plain `qvm-ls --class DispVM`, as run (the transcript shows its table form, not the raw-data form).

N4. "It stays in `qubes.xml`" (pronoun). Accepted: "One of them, checked in the trace, still has `auto_cleanup` on and an entry in `qubes.xml`."

N5. Anchor the history to the affected version, don't imply the branch still lacks a fix. Accepted: the cause sentence names the commit on `release4.3`, and "Fix: QubesOS/qubes-core-admin#1005, merged into `release4.3` for qubes-core-dom0 4.3.55."

N6. Scope decisions. Kept: six headings, release with package version, unchanged title, no security claim, no correction diary.

## ai-gateway/gemini/gemini-4-neon

B1. Verbatim output and the fold. Accepted (see GPT B2).

B2. "but no volumes". Accepted (see GPT B1).

B3. "Full log" points to a summary README. Accepted: the link now goes to the raw transcript, labelled "Raw log: run.txt".

B4. "finding by unknown" leaks a raw field value. Accepted in part: "finding by an unknown model". The attribution record has no finder for this issue (RESUBMIT-ATTRIB, `work/attr-11348.json`), and the 9 Dec record is not in this lane's inputs, so the model can't be recovered here; plain words say so instead of guessing.

N1. Clause order in sentence 1. Accepted (see GPT N1).

N2. `dispNNNN` and the unformatted path. Accepted: no qube-name pattern in the summary; the path is in backticks.

N3. "It stays in `qubes.xml` with `auto_cleanup` on". Accepted (see GPT N4).

N4. "unnamed disposable" against the glossary's "disposable". Accepted: the body says "disposable"; the contrast with named disposables appears once, in the cause sentence.

N5. `@dispvm` path not tested; reboot not shown. Accepted: "I ran only `qvm-run` in dom0, not a call to `@dispvm` from a qube through qrexec." The reboot claim is gone.

N6. Branch as the actor; no permalink to the revert. Accepted: "Commit [a91f44d](https://github.com/QubesOS/qubes-core-admin/commit/a91f44d43350a03b4fbabf6b41eacb46acb88085) on `release4.3` reverted the cleanup on failed start to keep named disposables (#11042)."

N7. Package release suffix; numbered steps. Accepted: "R4.3 (`qubes-core-dom0` 4.3.53-1)"; numbered steps.

## ai-gateway/gemini/gemini-4-carbon

B1. "but no volumes". Accepted (see GPT B1).

B2. Model line: review list and text credit. Accepted: the review list names the earlier reviewer from the attribution record (Claude Opus 5.5) and the critics who returned a review on this text: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon in round 1, and Claude Fable 5.2, which council.py picks for round 2 with Opus 5.5 as author. If a critic named there returns no review, the judge removes its name before posting. Text credit: see GPT B3.

N1. Main clause first, no `dispNNNN`. Accepted (see GPT N1, Gemini N2).

N2. Modality for accumulation. Not needed now: "Each failed start leaves one more behind." states what the run showed, in the present for behaviour (S4).

N3. Numbered steps from qube creation. Accepted.

N4. "It", the path, a verbatim error line. Accepted (see GPT N4, Gemini N2, GPT B2).

N5. "Full log" label; branch as subject; reference forms. Accepted (see Gemini B3 and N6); cross-repository references stay fully qualified, qubes-issues references stay short.

style-check (wrapper with spaCy) --kind issue: exit 0, one WARN: S6 on the `Models used:` line (a trailer of fixed form that names every model). [low] S3 on "are removed" kept: in Expected the disposables are the topic. The proof README passes with 0 warnings.
