# Facts for QubesOS/qubes-core-admin#1000

Input for the prose step, not a text to post. Written 16 Dec 2026 by Claude Opus 5.5 from the final branch (base 54618967, two commits, tree f8a23152675d8f26384a7054a3f8053ad809068f), the shape round on that tree, and the live proof of that tree. Marks: V visible, T in the "Testing and verification" fold, F a fold below it (decisive lines only), P proof page only, X leave out.

## What the text is

The PR description, rewritten from scratch. It replaces the whole current body. The title becomes `Save firewall rules cloned from the disposable template [sec:mid]` (the fix commit's subject plus the tag the priority judge set on 16 Dec). End the body with the line `Fixes QubesOS/qubes-issues#11318`. Write no AI-disclosure line: that sentence is added after the text is written. Where the proof link goes, write the literal placeholder PROOF_URL.

## How the text opens (required)

The first paragraph gives the security grounds in the project's form. Its first sentence names the attacker with one of the words "untrusted", "malicious" or "attacker" (for example: "Untrusted software in a named disposable (for example a document opened there) ..."), says what it controls and which boundary it crosses. It says "named disposable", not just "disposable": the bypass was shown for named disposables only, so the text claims nothing about other disposables. The same paragraph says what was shown with the word "shown" or "showed" (for example "On Qubes OS 4.3.2 I showed ..."). Don't open with code names. Don't make the PR or the change the subject of a sentence ("The PR is two commits"): say "The first commit is the fix. The second adds its test." instead.

## Security grounds (V, first)

- Attacker: software in a named disposable whose disposable template the user restricted with firewall rules (for example a document or link opened in that disposable). It controls only what runs in that disposable.
- Boundary: the net qube's enforcement of the firewall rules the user set. After qubesd restarts, the named disposable gets the default rule, which accepts everything, and the firewall qube enforces that.
- Precondition: a named disposable whose disposable template has firewall rules other than the default, and a qubesd restart, which happens at every reboot and at every update of `qubes-core-dom0`.
- Shown on Qubes OS 4.3.2: the disposable template had the single rule `drop`. After `systemctl restart qubesd`, its named disposable listed `accept`, the firewall qube's QubesDB had `0000 = action=accept` for it, and 3 of 3 pings to the upstream qube got replies. With this change: `drop`, `action=drop`, 0 of 3.

## The problem and the change

- [V] Cause: `DispVM.__init__()` clones the template's rules in memory before the disposable's directory exists, and nothing writes `firewall.xml` later. So the rules are lost at the next load of `qubes.xml`, and a backup of the disposable has no `firewall.xml` either.
- [V] Change: once the directory exists (`domain-create-on-disk`), the disposable saves the cloned rules, unless loading them from disk already gives the same rules. So a disposable whose template has the default rules still gets no `firewall.xml`, as now.
- [V only if it fits in one clause, else X] Why not save always: it would give every disposable a `firewall.xml` and fire `firewall-changed` at every creation.
- [V, the one limit] Disposables created before the fix have no `firewall.xml`; their rules have to be set again.
- [X] The commit split: the fix, then its test (the first prose round's reader skipped this sentence, and commit recaps stay out of the visible text).

## Testing and verification (T: at most five plain sentences in all; the proof page has the rest)

- Where: a nested Qubes OS 4.3.2 test system, not real hardware, in three runs: the signed `qubes-core-dom0` 4.3.55-1, a package built from `release4.3` plus this change, the signed package again.
- Before and after: after a qubesd restart the named disposable of a `drop` template listed `accept`, `drop`, `accept`, and its pings got 3, 0 and 3 replies.
- Normal use and tests, in one sentence: a template with the default rules still gets no `firewall.xml`, a rule change on a disposable is saved, backup and restore keep `drop`, and the new unit test and CI's commands give each commit the same results as `main`.
- Not tested, then the link: real hardware, and the traffic of a disposable that keeps running across the restart. Full logs: PROOF_URL

## Decisive lines (F: one plain fold, quote exactly)

Signed 4.3.55-1, after `systemctl restart qubesd`, then the firewall qube's QubesDB once the named disposable starts:

```
  test-named:
0   accept  -     -         -        -               -          -       -
      0000 = action=accept
```

With this change, the same steps:

```
  test-named:
0   drop    -     -         -        -               -          -       -
      0000 = action=drop
```

## Proof page only (P)

- The table of all arms and the must-keep-working checks, the second run on temporary rules (`expire=`), the package build, CI per commit, the unit arms, the models per step.
- With this change a disposable that inherits a temporary rule gets that rule's timer; if it is removed before the rule ends, qubesd logs `firewall save error` once, at the rule's end. qubesd logs the same today for any qube removed with a pending temporary rule.
- 4.3 is affected (shown on 4.3.55-1); the change applies to `release4.3` as it is.

## Leave out (X)

How the bug was found, the PR's earlier head and its test class, the lab's host names and versions beyond the release, lane and audit names, the old body's tables, and any claim about unnamed or preloaded disposables.
