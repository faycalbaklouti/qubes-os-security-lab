# Facts for QubesOS/qubes-core-admin#1036

Input for the prose step, not a text to post. Written 16 Dec 2026 by Claude Opus 5.5 from the final branch (base `main` e4f81ba1, three commits, tree 4207ceb7078d32d28ce309b858093929ac2214e8), the shape round on that tree (clean, ship) and the raw logs of this tree's own live runs of 16 Dec (proof folder `proof-for-publish/QubesOS__qubes-core-admin__1036-r3`). Marks: V visible, T in the "Testing and verification" fold, F a fold below it (decisive lines only), P proof page only, X leave out.

## What the text is

The PR description, rewritten from scratch. It replaces the whole current body, including its results table and its trace folds. The title becomes `Drop expired firewall rules on resume [sec:low]` (the fix commit's subject plus the tag). There is no issue: the PR carries the explanation, so the body has no `Fixes` or `Related to` line. Write no AI-disclosure line: that sentence is added after the text is written. Where the proof link goes, write the literal placeholder PROOF_URL.

## How the text opens (required)

Write every issue or PR reference with its repository, for example `QubesOS/qubes-core-admin#999`; a bare `#N` links to the wrong repository.

The first paragraph gives the security grounds in the project's form. Its first sentence names the attacker with one of the words "untrusted", "malicious" or "attacker" (for example: "Untrusted software in a qube that the user restricts with firewall rules ..."), says what it controls and which boundary it crosses. The same paragraph says what was shown with the word "shown" or "showed" (for example "On Qubes OS 4.3.2 I showed ..."), and ends with why the priority is low. Don't open with code names. Don't make the PR or the change the subject of a sentence ("The PR is three commits"), and don't describe the commits one by one.

## Security grounds (V, first)

- Attacker: untrusted software in a qube that the user restricts with firewall rules. It controls only that qube's own traffic.
- Boundary: the firewall qube's enforcement of the rules the user set. After a suspend, the firewall qube keeps forwarding traffic that only an ended temporary rule allows, while `qvm-firewall list` in dom0 already shows that rule as ended.
- What a temporary rule is, in one clause: a rule with an end time (`expire=`), which is what Qube Settings writes for "Allow full access for N min".
- Precondition: such a rule is active when the system suspends. Default settings otherwise.
- Shown on Qubes OS 4.3.2 with the signed `qubes-core-dom0` 4.3.53-1: the rule stayed in the firewall qube's QubesDB 157.8 s after the wake-up, and 655 UDP packets and 132 TCP SYNs that only this rule allowed reached the qube upstream of the firewall qube after the rule's end. With this change the rule left QubesDB 1.1 s after the wake-up.
- Why the priority is low, in one sentence: the qube gets no more network time than the user granted; it gets the rest of it after the wake-up.

## The problem and the change

- [V] Cause: `Firewall.save()` schedules the end of a temporary rule with `loop.call_later()`, and that clock doesn't advance while the system is suspended. So after a resume the rule stays for as long as the system slept, at most the time the rule had left.
- [V] Change: before `internal.SuspendPost` resumes the qubes, it saves the firewall of every qube that has a rule with an end time, in the loop that already walks the qubes for the resume. Saving drops the expired rules, updates the net qube's QubesDB for a running qube and schedules the timer for the rules still valid. The resume tasks only start after that loop, so every save comes before the first qube runs again.
- [V, one clause] Why this design: it reuses `Firewall.save()` and adds no expiry logic. It is independent of QubesOS/qubes-core-admin#999; either can merge first.
- [V, the one limit] With the fix, packets that only the ended rule allowed still passed until the resumed firewall qube applied the update, 29.1 s after the wake-up in this test; dom0 can't shorten that part, because the firewall qube applies the change only once it runs again.

## Testing and verification (T: at most five plain sentences in all; the proof page has the rest)

- Where and what: a nested Qubes OS 4.3.2 test system, not real hardware, in three runs: the signed `qubes-core-dom0` 4.3.53-1, a package built from v4.3.53 plus these commits, then the signed package again, each with about three minutes of S3 sleep.
- Before and after: the temporary rule left the firewall qube's QubesDB 157.8 s, 1.1 s and 131.0 s after the wake-up, and 787, 31 and 289 packets that only it allowed reached the upstream qube after its end.
- Normal use, in one sentence: with the fix a temporary rule still valid at the wake-up kept working and ended on time, permanent rules kept working, every test qube was running after the wake-up, a halted qube with a broken `firewall.xml` only logged a warning, and a temporary rule without any suspend ended on time.
- Unit test and CI, in one sentence: the new unit test fails without the fix and passes with it, and CI's commands give each commit the same results as `main`.
- Not tested, then the link: real hardware, and a wall-clock step while a temporary rule is active. Full logs: PROOF_URL

## Decisive lines (F: one plain fold, quote exactly)

Signed 4.3.53-1, the S3 run (`summary.txt`, computed by the test's analysis script from the raw logs):

```
system sleep booked by dom0: last tick before sleep 1797391226.7, resumed 1797391433.9, slept 205.5 s
rule A removed:
  dom0 stops listing it (qvm-firewall list)    1797391438.3 = end +52.3 s, resume +4.3 s
  firewall qube QubesDB entry removed          1797391591.7 = end +205.7 s, resume +157.8 s
  firewall qube nftables rule removed          1797391605.1 = end +219.1 s, resume +171.2 s
```

With this change, the same run:

```
system sleep booked by dom0: last tick before sleep 1797393776.5, resumed 1797393969.1, slept 192.0 s
rule A removed:
  dom0 stops listing it (qvm-firewall list)    1797393971.5 = end +48.5 s, resume +2.4 s
  firewall qube QubesDB entry removed          1797393970.2 = end +47.2 s, resume +1.1 s
  firewall qube nftables rule removed          1797393998.2 = end +75.2 s, resume +29.1 s
```

## Proof page only (P)

- The table of the three runs (time asleep, the time the rule had left, when it left QubesDB and the firewall qube's nftables, the packets, the second rule that ends after the wake-up), the no-suspend runs, the must-keep-working checks, the package build and its comparison with the signed package, CI per commit, the unit arms, the merge with QubesOS/qubes-core-admin#999, the earlier runs with the first form of the hook, the models per step.
- The timer set before the suspend still fires later and saves the same rules again, as every expiry does today.
- `SuspendPost` now reads the firewall of every local qube, halted ones too (loaded once, then cached); a broken `firewall.xml` logs one warning per resume and the resume goes on.
- 4.3 is affected (shown on 4.3.53-1); the commits apply to `release4.3` without conflict.

## Leave out (X)

How the bug was found, the PR's earlier head and its separate loop, the old body's table and folds, lab and host names, build tags, lane names, KSM.
