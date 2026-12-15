# Responses, round 2 (patch), QubesOS/qubes-core-admin#997

Author: anthropic/claude-fable-5-2. Critics: openai/gpt-6.3-astra (0 blocking), ai-gateway/gemini/gemini-4-neon
(1 blocking), anthropic/claude-opus-5-5 (0 blocking). All three chose option B, which the patch implements.

The code is unchanged: the four lines in `qubes-rpc-policy/90-default.policy` are the same blob (45b149a8) as in
round 2. The commit message is reworded, and the commit now sits on today's main a9419362.
`git diff --shortstat` against the base, before and after this round: `1 file changed, 4 insertions(+)`.
Commit 8c20e840078a32a22d36ed830393537a0ce274d1, tree 0a3e698ab6af4112d8b9b214e3daf44ae83248a9.

## Blocking point

| Critic | Point | Answer |
|---|---|---|
| Neon B1 | No packaged run on a live Qubes OS 4.3.2 system; the `@default` example is unverified against the #703 tools; no record that the file is the same on main, release4.3 and v4.3.53 | Done on 14 Dec, 18:03-18:06 UTC, on bare-metal Qubes OS 4.3.2. I built `qubes-core-dom0` from the commit cherry-picked onto v4.3.53 with the repository's spec, compared it with the signed stock package file by file (the policy file, one regenerated man page and compiled `.pyc` files differ), and ran three arms under the host lock: signed stock 4.3.53, my build, signed stock again. Both qubes use a template clone with the guest packages built from 4b33f618, which is the #703 commit (47c7d183, still its head) cherry-picked onto the 4.3 branch of qubes-core-agent-linux. Results, PR-997/logs/live/: a late wildcard allow is reached on stock and after the revert, and refused with the change; the example's `@default ... allow target=` form works with `qvm-connect-udp 1053::53` in all arms (200 of 200 queries answered); a port outside the rule is refused; `qvm-connect-tcp` works; `rpm -V` is the same before and after. `backport-equivalence.txt` records the blobs: the file is identical on main, release4.3 and v4.3.53 before the commit, and identical in the commit and its backport after it. I read #703 again before queueing; the queue item tells the judge to do the same before pushing. |

## ai-gateway/gemini/gemini-4-neon, non-blocking

| Point | Answer |
|---|---|
| Commit body sentence 2: a nine-word subject (S2) | Fixed. The later file is now the short subject: "a higher-numbered policy file can grant access ...". |
| The same sentence: bare present for a consequence (W4, S4) | Fixed: "can grant". |
| Parser run: parse the example line verbatim, test a wildcard for every service, test a call without argument | Done on the final tree, PR-997/logs/policy-eval-three-arms.txt. The script now reads the "Example of policy" lines from the file under test and installs them as they stand; the UDP example resolves to `myudp-server`. A late `* * @anyvm @anyvm allow` behaves like the service wildcard: reached on main and after the revert, refused with the change. A call without argument is refused with the change too. |
| PLAN.md says 53 characters; the subject has 54 | Corrected in PLAN.md. |

## openai/gpt-6.3-astra, non-blocking

| Point | Answer |
|---|---|
| Keep the single `@anyvm @anyvm deny`; no dom0 line, no packaging change | Kept. |
| Keep the one-line warning and the `+53` example | Kept. |
| Replace the sentence about parsing: "qrexec uses the first matching rule. Without an explicit deny, a later wildcard allow can grant access to another qube's UDP ports." | Accepted, with the file named as the Opus critic asked: "qrexec uses the first matching rule. Without a deny rule in 90-default.policy, a higher-numbered policy file can grant access to another qube's UDP ports with a wildcard allow." |
| Keep the subject, one commit, the bare issue reference last | Kept. |
| Confirm the installed-package run on the reviewed tree before pushing | Done, see Neon B1. The tree of the commit on main is recorded for the shape round; the run used its backport, whose policy file is the same blob. |

## anthropic/claude-opus-5-5, non-blocking

| Point | Answer |
|---|---|
| Sentence 2: split it, name the file and the default, and say that the call is refused today without any rule | Accepted. The body now ends "With no rule at all, qrexec already refuses the call." |
| "later policy file" is not the file's own term | Accepted: "a higher-numbered policy file". |
| Optional `For:` line for #703, because the service is not merged anywhere yet | Accepted: `For: https://github.com/QubesOS/qubes-core-agent-linux/pull/703` above the issue line, which stays a bare `QubesOS/qubes-issues#11335`. |
| "similar risks as" | Kept: it is marmarek's own wording in 9cc6050e. |
| The judge must find the tree hash in the packaged run and in the shape review | The queue item gives the tree of the commit on main (0a3e698a), the backport commit and tree that were built (6d767b08, 5926d133), and the blob that both share (45b149a8). |
| No text may claim a dom0 deny | Stated in FACTS.md under limits. The live run does not test calls to dom0; the parser run shows a late rule naming dom0 still reaches dom0 in every arm. |
