# Round 3: state of the round and answers to every point

Written by Claude Opus 5.5 on 14 Dec 2026. Claude Fable 5.2 declined this turn (refusal fallback), so the answers below and the revision they describe are by Claude Opus 5.5.

## State of the round

Round 3 judged `comment.md` and the proof `README.md` that Claude Fable 5.2 wrote. It started at 21:01 UTC. GPT 6.3 Astra finished at 21:18 UTC and Claude Opus 5.5 at 21:19 UTC; both critiques are in this folder. The third critic, Gemini 4 Neon, never started: `council.py` lets a critic start only while fewer than 16 critic processes run on the host, and 19 to 24 were running all the time. The round's monitor would have stopped `council.py` at 21:56 UTC, so I stopped it at 21:52 UTC. That is why this folder has no `SUMMARY.md`. No critic process of this round was left running.

Read from the two critiques: GPT 6.3 Astra, 3 blocking points, "blocks submission"; Claude Opus 5.5, no blocking point, "ready after the non-blocking changes". Both chose option A (one top-level comment). Round 4 judges the revised texts with three critics.

Size: `style_check.py` counts 328 visible words in the round-3 comment and 327 in the revised one. The README grew from 1347 to 1484 visible words, because the critics asked for the sources of the limits (policy links for `release4.3` and `main`, the GUI daemon, the empty private volume) and for exact wording about the install.

## GPT 6.3 Astra

Blocking:

1. "a disposable that runs its content" and "a qube whose content comes from the backup" mix restored settings with running backup-supplied content; the backup was empty (`02-backup.log`, size 0) and no data was restored (`run-pr.log`). **Accepted.** The README now says "the disposables of a template that it brings in" and "the disposables of a template from the backup". A new Limits line says the template's private volume was empty, so the runs show the device assignment and nothing about what runs inside the disposable. The comment never used the phrase; its first sentence now names what gets the device: "the disposables of a template that it brings in".
2. "The runs differ only in the qubes-core-dom0 files" and "no PCI device" claim more than the negative runs checked. **Accepted.** The README now says that all four runs checked which PCI devices are assigned to the new disposable and that only the two runs with a VF started it. The table, the check section and the unit-test text say "no PCI device assigned". The third run's missing workaround is stated where the workaround is. The comment says "a disposable with no PCI device assigned".
3. "copying its two changed Python files over the packaged ones" misdescribes the install. **Accepted.** Limits now: for the pull request the install script replaces `qubes/vm/dispvm.py`, adds the extension in `qubes/ext/sriov.py` and registers its entry point; for the fix it also replaces `admin.py` and `gui.py`; no package was built; the hash comparison names the three files that `install-pr.log` (lines 11-13) compared.

Non-blocking:

- Separate proposed from released behaviour in the first sentence. **Accepted:** "With this PR, a malicious backup restored in paranoid mode can get a PCI device assigned to the disposables of a template that it brings in."
- Drop "only"; "Each new disposable of that template then gets" sounds unconditional. **Accepted:** "A new disposable of the template can then get a VF, if dom0 has a free one with the ID that the backup names."
- "Today QubesOS/qubes-issues#9963 stops this one step earlier" and "the `KeyError` of that issue" leave the failing step unclear. **Accepted:** "Until QubesOS/qubes-issues#9963 is fixed or worked around, creating a disposable from such a template fails." The test paragraph names the workaround that the test used.
- Too long: drop the setup sentence and "The question stays if the pool moves to another event". **Accepted in part.** The event sentence is gone. The setup sentence is folded into the line before the journal excerpt ("refused the VF assignment that the backup also listed"), because without it the second journal line has no explanation.
- "the way #904 protects tags" reads as all tags. **Accepted:** "The protected tags of #904 use the same kind of check."
- "No released Qubes OS is affected" goes beyond the evidence, and "the pull request is merged" is not needed for what was shown. **Accepted in part.** The README now says "No released Qubes OS has the feature: it exists only in the pull request", and Limits adds that neither `release4.3` nor `main` has the extension (checked with `git ls-tree` at d092db8b and a9419362). The precondition now reads "the extension from the pull request is in use".
- The opening and the grounds repeat each other; "Both are below" describes the page. **Accepted:** the second opening paragraph is gone, and "Shown" names the runs.
- "The third run has the fix instead and needs no workaround." **Accepted:** "The third run used the fix for that issue instead and needed no workaround."
- "runs the same chain without hardware" suggests a full restore; the skip wording hides which test was skipped. **Accepted:** "checks the same chain at the level of the Admin API, without hardware and without a restore"; "Test 003 was skipped on the two trees where creating the disposable raised `KeyError`."
- The duration, the cleanup, the branch comparison and KSM on the host are not established by the files given. **Accepted in part.** The duration is gone. The branch comparison now links the policy file at `release4.3` d092db8b (4.3.55) and at `main` a9419362; the `release4.3` file has the same sha256 as the base (6b899b5f), and `main` adds three `admin.vm.CreateInPool` rules (`diff` in this lane). The cleanup rests on `99-cleanup.log`, which is in the proof folder. KSM on the KVM host was read on the host (`/sys/kernel/mm/ksm/run` was 1 at 21:04 UTC; NOTES.md) and stays as a caveat. The narrower `rpm -V` sentence stays.
- Keep the split between the comment and the README. **Kept.**
- Keep both disclosure lines. **Kept;** the text step now names Claude Opus 5.5 as well.

## Claude Opus 5.5

- Paragraph 1, last sentence: "this", "one step earlier", "Today ... until". **Accepted:** rewritten as above.
- Paragraph 1, fourth sentence holds two propositions. **Accepted:** split; the second starts "The manual also lists".
- "I tried it" points back across a paragraph. **Accepted:** "I tested this on Qubes OS 4.3.2 ..."
- Paragraph 3: "its workaround", the clause in the middle, two results in one sentence. **Accepted:** "I used the workaround from QubesOS/qubes-issues#9963, which replaces the creator tag in dom0." The two results are two sentences.
- Paragraph 4: "stopped it" and "the way #904 protects tags". **Accepted:** "In my test, a dom0-only check kept the restore from setting `sriov-pool`. The protected tags of #904 use the same kind of check."
- Length; the #9963 condition twice. **Accepted in part.** The condition is stated once, in paragraph 1. Paragraph 3 names the workaround that the test used with the full reference, because "that issue" would point back across a paragraph and a code block (W7).
- Sentence 1 doesn't say what the device is assigned to. **Accepted:** "to the disposables of a template that it brings in".
- The disclosure says "GPT 6.3 Astra" but a routing table says "GPT 6.2 Astra". **Rejected, with evidence.** The verifier lane's session records `openai/gpt-6.3-astra` for its 50 messages, and `council.py` starts that critic as `openai/gpt-6.3-astra`. "GPT 6.2 Astra" is a routing category that none of this work used. Round 4's `SUMMARY.md` records the model each critic actually ran on, and the disclosure will follow it.
- Limits should say that the lab started the GUI daemon. **Accepted:** new Limits line. The source for what a desktop session does is `etc/qvm-start-daemon.desktop` in qubes-core-admin-client (`Exec=qvm-start-daemon --all --watch`), linked.
- "four live runs" against five run logs. **Accepted:** "four restores of the same backup on Qubes OS 4.3.2, one check that dom0 can still use the pool, and unit tests on five source trees."
- Optionally name QubesOS/qubes-core-admin#1025 in the comment. **Not taken:** the README names it, and the comment stays shorter.
