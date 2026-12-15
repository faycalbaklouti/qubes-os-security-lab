# Answers to round 3 (patch) of RESUBMIT-w2a-PR1011

Written on 15 Dec 2026 by Claude Opus 5.5 (the lane's writer while Fable 5.2 access is constrained; the code of
rounds 1-3 was written by Claude Fable 5.2). Outcomes follow qubes-code-quality C3.8: (a) fixed in the owner,
(b) fixed with a new branch after a failure reproduced on the built package, (c) outside this change, own tracker
item, (d) rejected with the reason.

`git diff --shortstat a9419362`: before this round `2 files changed, 47 insertions(+)` (39d53465), after
`2 files changed, 51 insertions(+)` (ac9afc58, tree 6ac8737048fed14eda851b9e87b47ac9f9fced37). The non-test part
stays 24 lines; the test grew by 4 lines for the two cases Neon and Opus asked for.

## GPT 6.3 Astra

B1. Refused disposable left as a halted qube (R5). (c) The leftover comes from v4.3.53, which has no cleanup after
a failed disposable start. release4.3 got that cleanup in 3b2dcc1b and 5e6c1d25, first released in v4.3.55
(`git merge-base --is-ancestor`: not in v4.3.53, in v4.3.55); main has it since 4a97c1bf. The new handler raises
inside `QubesVM.start()`, so `DispVM.start()` handles it like any other failed start (main `qubes/vm/dispvm.py`
`start()`: kill, then `_delete_domain()` for an `auto_cleanup` disposable that isn't running). A scratch unit test in
the dispvm fixtures makes `QubesVM.start()` raise this error: on main the disposable is removed from the collection
and its storage is removed; on v4.3.53 it stays (PR-1011/logs/scratch-dvm-refused.txt). So nothing accumulates on
main, and on 4.3.53 the leftover is the existing bug, not one of this handler. The live re-run on the rebuilt
backport repeats R5 with two refused requests and shows the full qvm-run output. The "Domain is powered off" line
is qvm-run's own cleanup in qubes-core-admin-client: `DispVM.cleanup()` catches `QubesVMNotRunningError` only, so
after any failed disposable start its kill raises over the original error. Tracker note, outside this repository.

B2. Claims wider than the check. (a) Commit message: "so that a refused start changes nothing" is replaced by
"Refuse such a start at domain-pre-start, before storage is started and firewall rules are written." The limit is
stated: "Two starts at the same moment can still both pass if libvirt doesn't know the qubes yet, as with two new
clones." Comment: "a starting qube counts too" is replaced by "is_halted(), not is_running(): a paused or halting
qube still has its address", which claims nothing about starting qubes.

N1 (keep the refusal in NetVMMixin before storage), N2 (keep the single pass), N4 (keep the numbered test and the
fixture): kept as they are.

N3. Message. (a) Now "IP address already in use on {!s}".format(self.netvm), without the other qube's name.

N5. "The running qube then has the new qube's firewall." (a) Deleted; the sentence before it says what happens.

N6. "The usual way to get there ..." (a) Replaced by "This happens, for example, when a clone of a qube with a
manually set IP starts while the original runs." No frequency claim; "manually set IP" kept.

N7. Disposable sentence. (a) "Disposables inherit a manually set IP from their template, so while one of them runs,
another one can't start."

N8. Subject, single commit, `Fixes` line: kept. The PR text names the 4.3.53 backport and the 50 container failures
that are the same on main (prose step, FACTS.md).

N9. The revision drops the checks on live property changes that our 11 Dec comment described. Kept for the prose
step: the reply that goes with the revision corrects that comment (FACTS.md, references).

## Claude Opus 5.5

N1. "this" without antecedent. (a) The second paragraph now starts with the imperative "Refuse such a start".

N2. "get there" vague. (a) Same change as GPT N6.

N3. No test for the missing-netvm guard. (a) The test now fires domain-pre-start on netvm1 (netvm=None). New
mutation "a qube without a netvm is not skipped" fails with AttributeError.

N4. Subtests sharing state. (a) The subtests are gone; the test is a sequence of plain asserts, and the
`is_halted` mock is a decorator whose return value the test sets.

N5. "running" in the message for a halting qube. (a) Message changed (GPT N3). Refusing while the other qube halts
stays, as Opus says, because the netvm keeps the old interface until then; the PR text can say that switching needs
`qvm-shutdown --wait` (prose step).

N6. Preload refill not run. (a) Added to the live re-run as step R5c: a disposable template with a manually set IP
and `preload-dispvm-max=1`, the preloaded disposable taken into use, the refill start observed.

N7. 4.3 simultaneous starts in the PR text. Kept for the prose step (FACTS.md limits).

N8. Name of the other qube in the message. No change, as Opus recommends.

## Gemini 4 Neon

N1. Comment overstates `is_halted()`. (a) Same change as GPT B2.

N2. Missing branches in the test. (a) Added: the same address on a qube behind netvm2 (new mutation "qubes behind
other netvms count too" fails), the no-netvm case (Opus N3); the IPv6 case no longer leaves state behind for a later
subtest, because there are no subtests.

## Choice

All three critics chose option B again: one `domain-pre-start` handler on `NetVMMixin`. Kept.
