# Facts for the prose step: QubesOS/qubes-core-admin#1011 (revision)

Written on 15 Dec 2026 by Claude Opus 5.5 from the final diff (commit 1f6843f5458b47e92507bd8658e406ee0364c9f3,
tree 1639582a813d90a49a97c4634d232844aa784698), the proof folder
`proof-for-publish/QubesOS__qubes-core-admin__1011-revision/` (live run of 15 Dec) and the live PR and issue
(re-read on 15 Dec at 21:30 UTC: nothing new on either since 11 Dec). It replaces the lists of 14 Dec (earlier
commit 39d53465) and of 15 Dec 16:44 UTC (commit e5169248, placements from before the 15 Dec rule on testing
info).

Two texts are to be written:

1. The PR description (qubes-description-quality D2), written again from this file.
2. One short comment on QubesOS/qubes-issues#11365 (D5.2). It corrects what we wrote there on 11 Dec.

The title changes with the commit subject: `Refuse to start a qube with an IP in use on its netvm [bug:low]`.
The tag stays the issue's tag.

Placement (D1.2, D2.6): V = visible description; T = the bold `Testing and verification` spoiler, the first
fold; F = the lower-priority plain trace folds below it; P = stays in the proof folder; X = leave out. How it was
tested, the environment, before and after, the regression check, untested scope and the proof link are T, never V.

## Text 1, the PR description

| # | Fact | Place |
|---|---|---|
| 1 | Symptom: when a qube starts with the IP address of a qube that already runs behind the same net qube, the firewall rules kept for that address become the new qube's, and the running qube's own rules no longer apply. In the run the running qube's `drop` was replaced by the clone's `accept` (fact 10). | V, first. Sentence 1 names no file, function or property. The run's result itself is T. |
| 2 | Who and when: someone who clones a qube with a manually set IP and starts the clone while the original runs. `qvm-clone` copies the IP. Automatic addresses are unique, so qubes without a manually set IP are not affected. | V, one sentence |
| 3 | Cause: the net qube keeps each qube's firewall rules under its IP address, so the second qube's rules are written over the first qube's. | V, one sentence |
| 4 | The change: qubesd refuses to start a qube while another qube on the same net qube, not halted, has one of its addresses (IPv4 or IPv6). The error is `IP address already in use on <net qube>`. | V, one sentence |
| 5 | Why this design: marmarek wrote on the issue that the same IP on several qubes "should be okay, as long as they are not running at the same time", and that a clone is supposed to be a copy. So halted qubes may still share an address and `qvm-clone` still copies it. The check runs where the repository refuses other starts, before storage starts and before any firewall rule is written. | V, one or two sentences; quote marmarek only if it fits in a clause |
| 6 | Behaviour change beyond the reported case: a disposable template with a manually set IP gives that IP to its disposables, so while one runs, another one is refused, including the refill of a preloaded disposable. | V, one clause (D2.3) |
| 7 | Limit: the commit checks a start, not a later change of `netvm` or `ip` on a running qube, and two qubes that start at the same moment can both pass. | V, one sentence; it is the limit that can change the merge decision |
| 8 | 4.3 is affected too, and the commit applies to release4.3 (d092db8b) as it is, with the same added lines. | V, one clause (the repository guide asks to say whether 4.3 is affected) |
| 9 | Where it ran: bare-metal Qubes OS 4.3.2, with `qubes-core-dom0` 4.3.53 rebuilt as an RPM with the change, installed between two runs with the signed package. | T, one sentence, with the proof link |
| 10 | Before and after: with the signed package the clone of a running qube starts, the rule for the shared address in the firewall qube becomes the clone's `accept`, and the clone's ping gets a reply. With the change the start is refused and the rule stays `drop`. With the signed package again, as in the first run. | T, two sentences |
| 11 | The one example: step 2 of the run, before and after. From `logs/run-stock.log` the lines `$ qvm-start work-clone`, `qvm-start exit code: 0`, the QubesDB line with `action=accept` and `from work-clone: ping 10.137.0.16: reply`. From `logs/run-patched.log` the lines `$ qvm-start work-clone`, `Error: IP address already in use on test-fw`, `qvm-start exit code: 1` and the QubesDB line with `action=drop`. | T, one code block |
| 12 | Still works with the change: the clone starts once the original is halted; a clone with an automatic IP runs beside the original; the same manually set IP behind another net qube runs at the same time; a refused start leaves the qube's volume revisions as they were. | T, one sentence |
| 13 | The package was built from commit e5169248. The final commit only drops a two-line comment from the handler and reuses a fixture qube in the unit test; Python's ast module gives the same result for `qubes/vm/mix/net.py` in both (`logs/ast-equivalence.txt`). | T, one clause next to fact 9 |
| 14 | On 4.3.53 a refused disposable stays behind as a halted qube, as any disposable whose start fails does there. | T, one clause, without the traceback; say nothing about main. The R5 and R5c traces are in the folds. |
| 15 | Seen in the run, the limit of fact 7: two halted qubes started together, two new clones started together and two preloaded disposables all started, with and without the change. | T, one sentence |
| 16 | The unit test fails on main, passes with the commit and fails again after a revert; each of seven single conditions removed makes it fail. CI's test and lint commands give the same result on main and on the branch, with one test more. | T, one sentence; details F |
| 17 | Not run live: a build of main. qubesd from main uses a libvirt constant that Qubes OS 4.3.2 doesn't have. On main the change is covered by the unit test and CI's commands. | T, one sentence (the case a reviewer would assume was tested) |
| 18 | The three arms, the unit test and CI's commands in full: `traces.md` of the proof folder, five folds. | F |
| 19 | Package comparison (625 paths; two source files, one man page and 250 compiled files differ), checksums, `rpm -V` output, the setup log, the AST comparison. | P |
| 20 | From reading main, not run: `start()` there marks a qube as starting before the event fires, so of two qubes that libvirt already knows, the second is refused. Two qubes that were never started can still both pass. | X unless a maintainer asks. Do not state it as tested. |
| 21 | The options that were not taken, the council rounds, how the commit shrank from 1093 added lines to 45, the earlier runs of earlier commits. | X (D2.9: current state only) |

### Limits the text must respect

- "Refused" and "starts" are the observed results on the 4.3.53 package. Nothing was observed on a build of main.
- Do not write that two qubes can no longer run with the same IP. Starts at the same moment are not caught.
- Do not write that `netvm`, `default_netvm` or `ip` changes are refused. The old head did that; this commit
  does not.
- Do not claim what main does with a refused preloaded disposable; main was not run.
- Claim the rule replacement only. In the stock run the original qube's ping got no reply before and after the
  clone started; only the clone's ping got a reply.
- The live package has the code of the final commit (fact 13), not its exact tree: say "with the change", and
  name e5169248 only inside the Testing spoiler.
- `rpm -V qubes-core-dom0` printed one line, a mode difference on /var/run/qubes, before the first swap and after
  the last. Do not write "clean".
- In the body and its folds the qubes have role names: `work`, `work-clone`, `test-fw`, `test-net`, `test-dvm`,
  `pair-a`, `pair-b`. The rebuilt package has the release tag `pr1011`. The proof README lists every replaced
  name. The folds in `traces.md` already have no host name, boot id or internal path.
- Use "net qube", "firewall qube", "manually set IP" and "disposable template" (the project's terms; unman
  objected to "static IP" on the issue). The commit message says "netvm" as the repository's log does.

### Trailer lines, in this order

```
Fixes QubesOS/qubes-issues#11365
Models used: finding by <model of the 10 Dec finding, from that lane's record>, verification by Claude Fable 5.2 and Claude Opus 5.5, patch by Claude Fable 5.2 and Claude Opus 5.5, review by <the critics of the council rounds, from SUMMARY.md of rounds 1 to 7>, text by <the model of the prose step>.
Written with AI assistance.
```

Models, from this lane's records (the `model` of each assistant message in the transcripts on aws2): the handler's
design, its first code and message, the first unit, CI and live runs are by Claude Fable 5.2 (14 Dec; the Gemini
turns of 16:09 to 16:19 UTC that day wrote nothing that is used). The round-3 to round-6 changes (the test, the
error message, the commit message, the two removals of shape round 6), the 15 Dec live run and the checks of the
final commit are by Claude Opus 5.5, the writer while Fable 5.2 access is constrained. The council critics are
listed in each round's SUMMARY.md; GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 reviewed.
This lane has no record of the model that found the issue on 10 Dec or wrote the commit this revision replaces
(a64b06fa, which names a tool). After the push that commit is no longer on the branch.

## Text 2, the comment on QubesOS/qubes-issues#11365

Why it is owed: on 11 Dec at 12:57 UTC we wrote there that #1011 also runs its check on `netvm`,
`default_netvm` and `ip` changes, and that moving a running qube to a net qube where a running qube has its IP
is rejected. unman answered that comment, so it can't be edited. With this revision those sentences are no
longer true.

Facts for the comment, in this order, two or three sentences:

1. #1011 is now one check when a qube starts: qubesd refuses the start while another running qube on the same
   net qube has its IP address.
2. It no longer checks a change of `netvm`, `default_netvm` or `ip` on a running qube, so what we wrote above
   about those no longer holds.
3. Halted qubes may still share an address and `qvm-clone` still copies it, as marmarek described.

Tone: plain, no apology paragraph, no recap of the thread. It ends
`Written with AI assistance (<steps and models>).` It gets its own council round and `style-check --kind reply`.

Post it after the push, on the issue, as one comment. Nothing is posted on the PR: nobody has commented there.

## References

- PR: https://github.com/QubesOS/qubes-core-admin/pull/1011, head to replace
  a64b06faa969526518283c7f308504b3cb766ddb, branch `fix/refuse-running-duplicate-ip`.
- Issue: https://github.com/QubesOS/qubes-issues/issues/11365. marmarek's two comments of 11 Dec (12:50 and 13:04
  UTC) and unman's of 12:59 UTC are in PR-1011/context/issue-11365-thread.md.
- Proof: `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/acbd96320e9abef4644c2d9bc958a6499a45b08c/proofs/QubesOS__qubes-core-admin__1011-revision/README.md` = the permalink of `README.md` in the proof folder once the judge has published it as
  `proofs/QubesOS__qubes-core-admin__1011-revision/`. The page now linked from the PR body describes the old
  head.
- Where the repository refuses starts: https://github.com/QubesOS/qubes-core-admin/blob/a9419362/qubes/ext/backup_restore.py#L33-L40
  and https://github.com/QubesOS/qubes-core-admin/blob/a9419362/qubes/vm/mix/dvmtemplate.py#L124-L142.

## The live body

The body now on the PR describes the 1093-line head: live interface tracking, the refused property changes, the
clone change. Write the description again from this file (D2.9). Nobody has quoted the old text.
