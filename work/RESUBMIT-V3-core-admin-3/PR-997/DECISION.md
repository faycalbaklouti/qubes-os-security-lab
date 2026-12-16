# QubesOS/qubes-core-admin#997: decision

Decision: **rewrite: take the earlier rework's four-line commit** (kind `pr-revision`). Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3) on 16 Dec 2026.

## The PR today

"Deny qubes.ConnectUDP by default like qubes.ConnectTCP [feat:mid]", head 6a5c0d0a, one commit, 7 added lines in `qubes-rpc-policy/90-default.policy`. No review or comment by a person. Its patch and first text were written by GPT 6.2 Astra (DEEP-ATTRIB), so that code can't stay under this rework's rule.

## The code

The held rework of lane RESUBMIT-CODE-core-admin-w2a (held item RESUBMIT-CODE-core-admin-w2a-997): commit e3e4525e on main a9419362, tree 0a3e698a, four lines written by Claude Fable 5.2 in the form of the `qubes.ConnectTCP` block above them (a one-line warning in the form marmarek used in 9cc6050e, an example, one `@anyvm @anyvm deny` line). It drops the head's extra `@anyvm dom0 deny` line, which the file has for no similar service. The Gemini 4 Neon fallback in that lane wrote policy copies into temporary folders for the parser run and built packages; it didn't edit the commit (its tool calls, /srv/lanes/RESUBMIT-CODE-core-admin-w2a/attempt-1/out.jsonl). The policy file hasn't changed on main since a9419362, and the commit merges into main fb2b66d8 without conflict. I would write these four lines myself, so the commit stays byte for byte.

One commit, no test commit: the repository has no unit test for default policy lines, and marmarek's policy-only commits add none (4b5ce64f, "Add default policy for qubes.Notifications service").

`git diff --shortstat` against the base: PR head 1 file changed, 7 insertions(+); this commit 1 file changed, 4 insertions(+).

## Live proof and companion

The live run of 14 Dec (bare-metal Qubes OS 4.3.2, signed package, rebuilt package, signed package again) and the qrexec parser run tested this commit (published at tracker 13df56b3). The policy decision depends only on the service name; #703 (ours, open) still names the service `qubes.ConnectUDP` at its head 47c7d183.

## Checks

- CI's commands on main a9419362 and on the commit: the same 50 failing test IDs (storage tests); pylint, mypy, black clean.
- style-check: commit message and shape 0 failures, 0 warnings. Shape round (COUNCIL/RESUBMIT-V3-core-admin-3-PR-997-shape round 1, GPT 6.3 Astra): ship.

## Kind, title, reply

`[feat:mid]` stays: the commit supplies the default policy for a new service; a call that matches no rule is already refused, the access shown needs an administrator's matching allow, and no applicable deny is bypassed. Title unchanged. No reply.
