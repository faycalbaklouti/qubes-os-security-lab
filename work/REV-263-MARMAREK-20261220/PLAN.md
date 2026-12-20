# Plan: answer marmarek's review of QubesOS/qubes-core-qrexec#263

Author: Claude Opus 5.5 (lane REV-263-MARMAREK-20261220). PR head `b21d985`, tree `ce404c67`, base `af10573`; `main` is now `b36b251` (docstrings only, merges cleanly).

## Problem

On the changed line `service = f"{transport_rpc}+{target_info['name']}+{request.service}"` (`qrexec/policy/parser.py:849`) marmarek asked "`self.target` as in the non-remote case?" and requested changes. The non-remote branch writes `target={self.target}` for qrexec-daemon, which accepts a name or `uuid:...`; the RemoteVM branch puts the target into the service name for the relay qube's transport script, which can find a RemoteVM only by name.

## Facts

- `self.target` stays `uuid:...` after `allow target=uuid:...` (`test_087_eval_override_target_uuid`) and when the caller gives `uuid:...` (`IntendedTarget.verify()` returns it as given). Prompt answers are always names.
- qubes-core-admin writes only `/remote/<name>` into the relay's QubesDB (`qubes/ext/relay.py` L38-42, main `fb2b66d8`); the doc's `qubesair.SSHProxy` reads `/remote/$target`. On 14 Dec, official 4.3.15 packages, a relay given `uuid:...` refused the call.
- Transport service string per tree (this lane's scratch run; NOTES.md has all six cases):

| Case | main | PR head | with `self.target` |
|---|---|---|---|
| `ask`, caller `@default`, RemoteVM picked (#10914) | `@default` | name | name |
| `allow target=uuid:X`, caller names another RemoteVM | caller's pick | name of X | `uuid:X` |
| `allow target=uuid:X`, caller names X | name of X, works | name of X | `uuid:X`, refused |

- With `self.target`, `test_136_execute_remotevm_redirected_by_uuid` fails (107 of 108 pass); PR head passes all 108.

## Options

K. Keep the code. Answer in his thread: `self.target` can be `uuid:...`, the relay finds RemoteVMs only by name, so with it `test_136` fails and a `target=uuid:` rule that works on `main` now would be refused. No push, no body edit, no new live run (the tree is unchanged and its proof stands).
S. Do as suggested: `{self.target}`, drop or rewrite `test_136`, edit the body, re-sign, re-proof.
C. Keep the line, add a one-line comment above it saying why the name, squash into the fix commit, re-sign, shape review, re-proof; reply "Added a comment".

## Trade-offs

- K: no new code to review; the answer rests on a test already in the PR and on the commit message, which says why ("The relay looks RemoteVMs up by name, and a request or a policy can give the target as "uuid:..."."). The PR stays in "changes requested" until he reads the reply.
- S: matches the sibling branches, fixes #10914 and the name redirect, but a `target=uuid:` rule for a RemoteVM would stop working after the update (case 3 of the table), and redirects by UUID would still not reach their RemoteVM.
- C: the next reader won't need to ask, but it adds a change nobody asked for, and a new tree means signing, a shape review and an end-to-end re-run for a comment. parser.py's comments are short section labels; reasons live in commit messages.

## Maintainers' preference, with evidence

K.
- Repository guide, section 7: "a behaviour that works stays, even if a peer relies on a bug" (qubes-core-qrexec#98, #204). S breaks a working `target=uuid:` rule.
- Repository guide, section 7: "Say why in the commit message" (#247). Ours does.
- Description skill D5.3 and the lane brief: when a suggestion would break a case, give one reason with its evidence and leave the decision to the maintainer ("If his suggestion would break a case our change meant to cover, show that case with a test and explain it in the reply instead").
- Description skill D5.1/D5.2: answer first, in his thread, one or two sentences, one reference.

## Reply content (written with prose_writer.py --kind reply, then a cut-only round)

1. `self.target` is still `uuid:...` after `allow target=uuid:...` or when the caller gives a UUID, but the relay finds RemoteVMs only by name (one link: core-admin `qubes/ext/relay.py` L38-42 permalink).
2. With `self.target`, `test_136` fails, and a `target=uuid:` rule for the RemoteVM the caller named, which works on `main`, would be refused; so I kept the name.
3. `Written with AI assistance (<steps and models>).`

## Questions for the critic

1. K, S or C?
2. One link in the reply: the core-admin lines, a small proof page with the table, or none?
3. What would a maintainer cut from the reply content?

## Choice (after council round 1, 20 Dec 2026)

K, as GPT 6.3 Astra also chose (round 1 clean, 0 blocking points). The code stays at tree `ce404c67`; no push, no body edit, no new live run. One reply in his thread, with the single core-admin permalink. It leads with the difference between the two consumers (the relay looks up names, qrexec-daemon also takes UUIDs), then says `self.target` would hand the relay a UUID after `allow target=uuid:...` even when the caller named that RemoteVM. If he still prefers `self.target`, a later lane implements it or withdraws (C6.3). Answers to every point: `round-1-RESPONSES.md`.
