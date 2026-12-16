# Facts for QubesOS/qubes-core-admin#1015

Input for the prose step, not a text to post. Written 16 Dec 2026 by Claude Opus 5.5 from the final branch (base 54618967, two commits, tree e5f5982c9f76e4bcc771abc1b3c15f988cb38728), the shape round on that tree and the raw logs of the live runs of that tree. Marks: V visible, T in the "Testing and verification" fold, F a fold below it (decisive lines only), P proof page only, X leave out.

## What the text is

The PR description, rewritten from scratch. It replaces the whole current body, including the "Security grounds" paragraph our judge put first on 14 Dec (its facts are below, with this run's numbers). The title becomes `Discard preloaded disposables with outdated firewall rules [sec:mid]` (the fix commit's subject plus the tag). End the body with the line `Related to QubesOS/qubes-issues#11372` (not `Fixes`: the issue also asks for tags, which this PR leaves out). Write no AI-disclosure line: that sentence is added after the text is written. Where the proof link goes, write the literal placeholder PROOF_URL.

## How the text opens (required)

Write every issue or PR reference with its repository, for example `QubesOS/qubes-issues#11372` or `QubesOS/qubes-core-admin#1000`; a bare `#N` links to the wrong repository.

The first paragraph gives the security grounds in the project's form. Its first sentence names the attacker with one of the words "untrusted", "malicious" or "attacker" (for example: "Untrusted content or code in a disposable ..."), says what it controls and which boundary it crosses. For this PR the first sentence must contain the words "controls what runs in that disposable" (for example: "Untrusted content or code in a disposable, such as a file or link the user opens there, controls what runs in that disposable."). The same paragraph says what was shown with the word "shown" or "showed" (for example "On Qubes OS 4.3.2 I showed ..."). Don't open with code names. Don't make the PR or the change the subject of a sentence ("The PR is two commits"): say "The first commit is the fix. The second adds its test." instead.

## Security grounds (V, first)

- Attacker: untrusted content or code in a disposable, for example a file or link the user opens there. It controls what runs in that disposable.
- Boundary: the firewall rules the user set for the disposable template, which the net qube enforces. The disposable reaches destinations those rules block.
- Precondition: preloaded disposables are on for that disposable template, and its firewall changed while one was waiting. The Qubes OS 4.3 initial setup turns preloading on by default on machines with at least 15 GB of memory (https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194).
- Shown on Qubes OS 4.3.2: a `drop` rule was put first in the disposable template's firewall. The next `qvm-run --dispvm` ran in the preloaded disposable that had been waiting, which still had only `accept` in the firewall qube, and 3 of 3 pings beyond the net qube were answered. With this change qubesd discarded that disposable, the request ran in a new one, and none was answered.

## The problem and the change

- [V] Cause: a preloaded disposable copies its disposable template's firewall rules when it is created. `is_preload_outdated()` compares volumes, one feature and properties with the disposable template, not the firewall, so `request_preload()` hands the disposable out.
- [V] Change: `is_preload_outdated()` also reports a firewall that differs from the disposable template's. `request_preload()` already discards an outdated preloaded disposable and takes another one or, if none is current, starts a normal one.
- [V, two short sentences] Behaviour beyond the fix: a firewall change doesn't replace waiting preloaded disposables at once, as a property change does. The next request discards them instead, because the existing refresh would also discard disposables that are still starting or already requested (on the stock package a request that waited for such a disposable stalled).
- [V, the one limit] Tags of the disposable template are still not followed. A disposable can carry tags its disposable template doesn't have (`tag-created-vm-with`), so comparing tags needs a decision on which ones count. That is the other half of QubesOS/qubes-issues#11372.
- [V, one sentence] The PR is two commits: the fix, then its tests (a unit check in `test_024_is_preload_outdated` and an integration test next to its siblings). Don't list more.

## Testing and verification (T: at most five plain sentences in all; the proof page has the rest)

- Where: a nested Qubes OS 4.3.2 test system, not real hardware, in three runs: the signed `qubes-core-dom0` 4.3.53-1, 4.3.53 with this change, the signed package again, with `preload-dispvm-max=1` on the disposable template.
- Before and after: after a `drop` rule was put first, the next request ran in the waiting preloaded disposable and 3 of 3 pings were answered with the stock package; with the change it ran in a new disposable and 0 of 3 were answered.
- Normal use and tests, in one sentence: an unchanged template still hands out its preloaded disposable and refills, a property change still replaces it, and the new integration test (in dom0) and unit test fail on the stock code and pass with the change.
- Not tested, then the link: real hardware, and the integration test with templates other than fedora-44-xfce. Full logs: PROOF_URL

## Decisive lines (F: one plain fold, quote exactly)

Stock 4.3.53, the request after the rule change:

```
    disp3490 (10.138.13.188) in the QubesDB of sys-firewall: 0000 = action=accept policy = drop 
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp3490 3 packets transmitted, 3 received, 0% packet loss, time 2007ms 
```

With this change:

```
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp9475 3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2022ms 
      qubesd: WARNING: vm.disp3103: Discarding preloaded disposable as it has firewall: rules
      qubesd: WARNING: vm.test-dvm: Found only outdated preloaded qube(s), falling back to normal disposable
```

## Proof page only (P)

- The cases of rules changed while a preloaded disposable is still starting (L1, L2), the qubesd-restart case (copied rules aren't saved, our open #1000, so after a restart the next request discards a waiting preloaded disposable of a template with its own rules and starts a normal one, once per restart), the integration-test arms, the unit arms, CI per commit, package builds, the models per step.
- A comment-only change of a template rule also marks preloaded disposables outdated, because the comparison is the firewall's own `__eq__`.
- A rule that expires on the template while a preloaded disposable waits isn't noticed: copied firewalls have no expiry timer (our open #999).
- 4.3 is affected (shown on 4.3.53); the change applies to `release4.3` as it is.

## Leave out (X)

How the bug was found, the PR's earlier head (tags, refresh handlers), the "unhandled exception" paragraph of the old body (the stock package logs the same), lab host names, lane names.
