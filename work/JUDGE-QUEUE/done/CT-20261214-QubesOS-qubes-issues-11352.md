# CT-20261214-QubesOS-qubes-issues-11352: done

Judge: JQ-COMMENTS-20261214 (I didn't write the planned text), 14 Dec 2026 04:41-04:42Z. Matrix inbox checked: no invisiblethingslab.com message after 2026-12-13T00:25Z.

Action: one reply to the reporter (emanruse) on QubesOS/qubes-issues#11352.
URL: https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7687829732
Verified: re-fetched through the API; body identical to the text below, renders as four paragraphs with "Written with AI assistance." last.

## Checks before posting
- Live thread at 04:41Z: 5 comments, the last is emanruse's of 13 Dec 14:36Z. Nobody had answered "What is the actual threat model here?" since.
- No maintainer comment or decision on the direction; labels unchanged.
- Duplicates: none. No other reply, no qubes-doc PR on the "fail closed" wording, and ACTIONS.md's last entry for #11352 is 12 Dec 15:26Z.

## What I changed in the plan and why
- The threat-model paragraph now opens with the direct answer ("On your question about the threat model: no attacker is involved."). He said our 12 Dec reply didn't answer it, so the answer comes first.
- "If stopping the service is meant to lift filtering" became "If a stopped service is meant to leave traffic unfiltered". On 12 Dec he asked what "lifts filtering" means, so the reply doesn't reuse that phrase.
- The apology now follows the concession, and "and the docs say traffic is blocked instead" became "but the docs say traffic is blocked".
- Kept as planned: the concession that the original write-up (our tracker trace, pasted in the issue body) framed it as a leak, no answer to the AI criticism, and the direction left to the maintainers.

## Posted text

~~~~markdown
You're right that the issue is the mismatch between the docs and what the service does, and sorry for the confusion. Our original write-up, which is what was pasted here, framed it as a leak, and that was wrong.

On your question about the threat model: no attacker is involved. Stopping or restarting the service takes root in the firewall qube, so nothing in a qube behind it can cause this. The only effect is on qubes behind it whose rules block something. While the service is stopped or restarting, those rules don't apply, but the docs say traffic is blocked.

So the patch only makes sense if the maintainers want the documented behaviour. If a stopped service is meant to leave traffic unfiltered, as you expect, the docs should say so and the patch can be dropped.

Written with AI assistance.
~~~~
