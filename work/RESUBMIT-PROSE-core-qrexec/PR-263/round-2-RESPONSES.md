# Round 2 (prose): answers to every point

Council item RESUBMIT-PROSE-core-qrexec-263, round 2, kind prose, artifact `body.md` with sha256 `aa37c4ed...` (kept as `rounds/round-2-body.md`). Result: blocking, three valid critiques, five blocking points. All three critics chose the same shape: no table, the symptom first, the cut header field marked `[...]` with a note in the first fold. Author of the text and of these answers: Claude Fable 5.2. The revised text is the artifact of round 3 (`rounds/round-3-body.md`).

## GPT 6.3 Astra (verdict: blocks submission)

Blocking:

1. "A `target=` redirect ended the same way": the redirect tests ran `test.Where`, not a file copy. Accepted. Now: "A test call redirected with `target=` also ran in the RemoteVM the caller named." Source: line `FAIL redirect` of `logs/live/1-official/regression-test.txt` and the case `redirect-by-uuid` of `logs/live/1-official/uuid-target.txt`.
2. The unit fold's note leaves out the earlier additional failure on the commit. Accepted. The note now says: "An earlier run there failed one more test on the commit, a socket test of the C agent (`BrokenPipeError`, full log in the record). That test passed 30 of 30 repeats on each tree." The fold also shows `logs/unit/ci-image-earlier-run.txt` and `logs/unit/ci-image-socket-test-30-runs.txt`; both have the sha256 of the files at the tracker commit. The error name is in the record's full log of that run (`logs/unit/ci-image-earlier-run-run-tests-commit.log`, 191 KB), which is too long to fold; the note points there.

Non-blocking:

1. Opening and order. Kept.
2. Security grounds: keep the content. Kept.
3. Remove the comma before "or". Done; "even when" now governs both alternatives.
4. "On the calling side, the stock `ask` rule for file copies is enough." Done.
5. "If the first matching rule denies the request, the call still fails." Done.
6. Cause and fix. Kept; `requested_target=` and other transports are not mentioned.
7. The UUID clause. Done: "..., so a call by UUID now works too", after the commit message's "a request or a policy can give the target as `uuid:...`".
8. Name the package and keep the topology visible. Done: "I tested the `release4.3` form of this change as `qubes-core-qrexec` 4.3.15 RPMs in dom0 of Qubes OS 4.3.2. One system stood in for both the calling and the remote system."
9. Tense, and the scope of the rollback. Done: the run is in the past tense, and "Reinstalling the official packages brought the misdelivery back." The sentence before it now also covers the redirected calls and the call by UUID, which Gemini's blocking point 1 asks for.
10. Limit the compatibility claim and state both test outcomes. Done: "The other calls I tested gave the same results before and after. Both new unit tests fail without the parser change and pass with it." The unit sentence is in the present tense, because it says how the tests behave (S4).
11. "I tested `main` (4.4) in containers only." Done, with the results Gemini asked for: "On `main` (4.4) I ran only container tests: the unit tests pass in a Fedora 41 container, and lint is clean."
12. The `release4.3` sentences. Taken with another subject: "`release4.3` needs its own form of the patch, because the changed line sits in different code there. The [test record] has that patch, the logs and a reproducer." With "The commit" as subject the checker warns (T6, the text as its own subject); it did so on my first draft.
13. Evidence placement. Kept.
14. Trailers and the qualified finding. Kept.

## Gemini 4 Neon (verdict: blocks submission)

Blocking:

1. The visible verification doesn't say whether the unit tests and lint passed on `main`, and leaves the redirect and UUID results after the fix unstated. Accepted. "With the patched packages, each call reached the RemoteVM dom0 resolved. That covers the file copies, the redirected calls and a call by UUID." Sources: `logs/live/2-patched/G1-...txt` and `G2-...txt`, the three `PASS` lines of `logs/live/2-patched/regression-test.txt`, and both cases of `logs/live/2-patched/uuid-target.txt`. "Reinstalling the official packages brought the misdelivery back": the third run repeated the prompt case with a named target, the redirects and the UUID cases, and each went to the named RemoteVM again. "Both new unit tests fail without the parser change and pass with it." "On `main` (4.4) I ran only container tests: the unit tests pass in a Fedora 41 container, and lint is clean." (`logs/unit/fedora41-commit.txt`: 406 passed; `logs/unit/lint-commit.txt`: black leaves 43 files unchanged, pylint 10.00/10 with 0 messages.) Nothing says hosted CI passed; the CI image's result is in the unit fold's note.
2. Overbroad wording on the redirect demonstration. Accepted (GPT, blocking point 1).

Non-blocking:

1. The pronoun and the half reason in the UUID sentence. Accepted: the commit message's sentence is back ("a request or a policy can give the target as `uuid:...`"), and "a call by UUID" replaces the pronoun.
2. Tense shifts and the splice in the verification. Accepted: past tense for the run; the live regression sentence and the unit sentence are separate; the unit sentence stands beside the `main` sentence.
3. The first sentence of the grounds. Accepted: no comma, and "even when" fits a prompt choice and an `allow` rule alike.
4. Distant antecedents and drifting terms. Accepted: "in a file copy, ... the file"; "One relay qube must serve both the named RemoteVM and the one dom0 chose"; "the RemoteVM the caller named" and "the named one" through the paragraph; "has that patch".
5. "The name the caller gave": a caller can also give a UUID. The sentence is gone. It repeated the sentence before it (the requested target), and Claude Opus 5.5 asked to cut repeats.
6. `kit/run.sh` in the fold note. Removed. The note says each `regression-test.txt` is "a version header followed by the output of `kit/repro-run.sh`".
7. The S6 warning on the model line. The scope stays; the warning is answered in the lane notes.

## Claude Opus 5.5 (verdict: blocks submission)

Blocking:

1. The policy in the first fold does not match the policy the runs used. Accepted. What I checked: the policy block of `logs/live/setup.txt` has no `+uuidredir` rule and has `+localdeny` on its line 22; `kit/policy.in` has `+uuidredir` on line 15 and `+localdeny` on line 24; both `must-keep-working.txt` logs say `29-rvtest.policy:24`; `logs/live/sequence.txt` shows the policy file installed at 15:01 UTC with 2174 bytes, which is the size of `kit/policy.in` rendered with the test machine's own qube prefix. The first fold's note now says: "The policy printed in `setup.txt` is the one first installed. The runs used `kit/policy.in`, which has one more rule, for the redirect by UUID." The hash is not in the note. The run headers' hash `3092ac03...` was taken on the file with the machine's own qube names (the proof page says so), so a reader cannot recompute it from the published kit; I could not reproduce it either (same size, another hash, with the names I tried). The log itself is unchanged.

Non-blocking:

1. "It" in the UUID clause. Fixed (Gemini, point 1).
2. "The qube the caller named". Fixed: "the RemoteVM the caller named".
3. "Or after". Resolved with "even when ... or ..." without a comma, so one conjunction governs both (GPT point 3, Gemini point 3).
4. "Both RemoteVMs" without an antecedent. Fixed: "One relay qube must serve both the named RemoteVM and the one dom0 chose". "The one dom0 chose" covers the user's pick and the rule's target; "picked" would cover the prompt only.
5. "Ended the same way". Fixed (GPT, blocking point 1).
6. Tense in the verification. Fixed.
7. A live and a unit result in one sentence. Fixed: two sentences.
8. "The expression" was never introduced, and "has it". Fixed: "the changed line sits in different code there" and "has that patch".
9. Order of the verification paragraph. Accepted: it opens with the `release4.3` form of the change.
10. "Played both sides". Fixed: "One system stood in for both the calling and the remote system."
11. `kit/run.sh` in the fold note. Removed.
12. Visible length against the repository's norm. Checked sentence by sentence: none of the grounds restates the first sentence, and one repeat was cut from the cause paragraph ("So the relay qube gets `@default`, or the name the caller gave"). The visible text has 407 words with the three trailer lines (356 without). The verification paragraph grew by the results that the other two critics' blocking points ask for.
13. The folds. Kept, after the visible text and before the trailer lines. The body has 50,091 characters; GitHub takes 65,536.
