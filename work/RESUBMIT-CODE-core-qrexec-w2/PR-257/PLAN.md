# Plan: QubesOS/qubes-core-qrexec#257 (author: Claude Opus 5.5)

## Problem

`qrexec-client-vm --buffer-size=N` with N above the default 64 KiB fails with "Data vchan connection failed" when the calling qube can't share that many grant pages (the gntalloc limit is 1024 pages unless the GUI agent raised it, and a 1 MiB call takes 513). The PR makes it retry once with 64 KiB and log a warning. No linked issue; a maintainer labelled the PR `Low priority`.

## Options

A. Keep the code, replace only the commit (it has the forbidden `Co-authored-by` trailer). +10 non-test lines, three tests (+53 -2).

B. Shrink: the retry (+10) with one test for the fallback, no usage-line change. About 25 lines.

C. Withdraw: close the PR with one short comment and push nothing (chosen).

## Evidence for C

- No caller: nothing in 205 audited repositories passes `--buffer-size`; our own unmerged QubesOS/qubes-core-agent-linux#703 is the only user and already avoids the failing case (it asks for 1 MiB rings only when the gntalloc limit is 16384 or more).
- No user report. QubesOS/qubes-issues#11059 shows the same message, but at the default size (xenstored transaction quota), which this change doesn't touch.
- The option is documented as a minimum; a silent fall back below it changes the contract for any future caller that relies on it.
- The maintainers' preference about minor PRs: they deferred this one (`Low priority`) and asked us not to send changes users won't notice (code skill C0.4: qubes-vmm-xen#230, qubes-desktop-linux-manager#364; marmarek on qubes-core-admin#999, "excessive micro-optimization").

## Trade-offs

- C leaves a real, if unlikely, failure unhandled. It stays visible in our tracker proof (`proofs/QubesOS__qubes-core-qrexec__257/`), and the PR can come back if someone reports it.
- B is small, but it spends a maintainer's review on behaviour that nobody needs and that changes an option's meaning.
- Closing one of our own PRs costs the maintainers nothing; a short comment says why.

## What the judge does

Close #257 with one comment written by the prose step from FACTS.md (what it would have fixed, why it is closed: no caller and no report, the fallback changes the option's meaning, and that it can come back if someone hits it). No push, no body edit.

## Decision after round 1 (15 Dec)

Round 1 produced no valid critique (two critics returned nothing, one timed out). The choice stays C (withdraw); round 2 judges this plan again.
