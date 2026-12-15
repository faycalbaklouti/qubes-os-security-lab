# QubesOS/qubes-doc#1787: decision

Decision: **rewrite (shrink)**. The two policy lines stay; the explanation the PR adds after example 1 goes. Diff against main `43dfee9c`: +4/-2 now, +2/-2 after.

Written by Claude Fable 5.2 (lane RESUBMIT-CODE-doc), 14 Dec 2026. PR state read anonymously at 13:50 UTC: open, head `fb42d7b3`, one commit, mergeable, no review, no comment, no label. Nobody but us has touched the thread.

## What the PR is for

The firewall page's recipe "Opening a single TCP port to other network-isolated qube" gives dom0 policy lines with `*` as the service argument in examples 1 and 2. With such a line the client qube can connect to every TCP port that listens on localhost in the target qube, not only to port 444. That was shown on Qubes OS 4.3.2 (proof linked from the PR).

## The three hunks of the head, one reason each

| Hunk | Reason | Verdict |
|---|---|---|
| example 1: `*` becomes `+444` (firewall.rst line 217) | this line is the bug | keep |
| example 1: two sentences, "The ``+444`` argument limits the rule to port ``444``. With ``*`` instead, ..." | explains the argument; fixes nothing | remove |
| example 2: `*` becomes `+444` (line 251) | this line is the bug | keep |

## Why the sentences go

1. They aren't needed for the fix. The section title and its first sentence already say that one port is opened, and after the change all four examples name a port (`+444`, `+444`, `+445`, `qubes.ConnectTCP+444`). The shipped default policy gives the same kind of example with no further words: `# Example of policy: qubes.ConnectTCP +22 mytcp-client @default allow target=mytcp-server` (qubes-core-admin `54618967`, `qubes-rpc-policy/90-default.policy` line 21).
2. Who wrote them. The lane's patch (EXP-U28; the judge's record says "audit and verification by Claude models (EXP-U28, EXP-U28-ver, Fable 5.2)", and the lane's own files name no model) had the two sentences. The second one was then reworded by the reviewer model: `EXP-U28-DOC-GEMINI-REVIEW/VERDICT.md` section 1 gives the replacement text, and that lane's transcript shows 23 of 23 assistant messages from `gemini/gemini-4-neon`. The judge session (Opus 5.5) put the reworded sentence into the commit (`JUDGE-QUEUE/done/EXP-U28-qubes-doc-connecttcp-single-port.md`: "Took the second-family review's more precise sentence for the page"). Since 14 Dec a Gemini model never words what we submit, and a judge session doesn't edit a patch.
3. It is what I would write. As the author I would change the two lines and stop: the owner of the problem is the two policy lines, and nothing else on the page needs to know about it.

## Owner and other places (CG1, CG2)

Owner: the two policy lines of examples 1 and 2. Places this patch changes: those two lines. `qubes.ConnectTCP` policy lines on main: 3 (lines 217, 251, 271); on the new head: the same 3, two of them changed. No second place does the same job: no other page of qubes-doc gives a ConnectTCP policy line (`user/advanced-topics/gui-domain.rst` line 142 links to this section).

## Left alone on purpose

Seen on the page, not part of this problem, not touched: "unstrusted" (twice), "for example ``10044``" above a command that uses `10444`, the prompt `[user@untrusted #]$`. These are wording nits with no security effect; they go into the lane's tracker note (`TRACKER-NOTES.md`), not into this PR.

## Must keep working (checked before and after)

- Example 1: `qvm-connect-tcp 444:@default:444` and `qvm-connect-tcp ::444` reach port 444 of `mytcp-service`.
- Example 2: `qvm-connect-tcp 10444:mytcp-service:444`.
- Example 3: with its `+445` line in the same file, `qvm-connect-tcp ::445` reaches `mytcp-service-bis`.
- Example 4: the two systemd units reach port 444.
- The documentation builds the way Read the Docs builds it (Sphinx, warnings are errors).
