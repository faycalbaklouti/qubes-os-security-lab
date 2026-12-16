# Council RESUBMIT-V3-core-admin-PR-1015-prose, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-round1.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 32 s |
| reader body-round1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-round1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-PR-1015-prose/round-1/cut-body-round1.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This happens when the rules changed while the disposable was waiting, because the net qube still enforces the old rules for it. It needs preloaded disposables on for that disposable template." WITH "If preloading is enabled for that template and its rules change while the disposable waits, the net qube still enforces the old rules."
- REPLACE "The Qubes OS 4.3 initial setup turns them on by default on machines with at least 15 GB of memory" WITH "Qubes OS 4.3 initial setup enables preloading by default on machines with at least 15 GB of memory"
- REPLACE "The next `qvm-run --dispvm` ran in the preloaded disposable that had been waiting, which still had only `accept` in the firewall qube, and 3 of 3 pings beyond the net qube were answered." WITH "The next `qvm-run --dispvm` used the waiting disposable, which still had only `accept` in the firewall qube. All 3 pings beyond the net qube were answered."
- REPLACE "With this change qubesd discarded that disposable and ran the request in a new one, and no ping was answered." WITH "With this change qubesd discarded it and ran the request in a new disposable. No ping was answered."
- REPLACE "A preloaded disposable copies its disposable template's firewall rules when it is created." WITH "A preloaded disposable copies its template's firewall rules at creation."
- REPLACE "Now `is_preload_outdated()` also reports a firewall that differs from the disposable template's." WITH "`is_preload_outdated()` now also reports firewall differences."
- REPLACE "`request_preload()` already discards an outdated preloaded disposable and takes another one or, if none is current, starts a normal one." WITH "`request_preload()` already discards outdated disposables and takes another or starts a normal one if none is current."
- REPLACE "Tags of the disposable template are still not followed. A disposable can carry tags its disposable template doesn't have (`tag-created-vm-with`), so comparing tags first needs a decision on which ones count. That is the other half of #11372." WITH "Template tag changes remain out of scope (#11372): a disposable can have extra tags (`tag-created-vm-with`), so comparing tags requires deciding which ones count."
- REPLACE "The first commit is the fix. The second adds its tests: a unit check in `test_024_is_preload_outdated` and an integration test next to its siblings." WITH "The first commit fixes the bug; the second adds a unit check in `test_024_is_preload_outdated` and an integration test alongside the others."
- DELETE ", not real hardware"
- REPLACE "I ran this on a nested Qubes OS 4.3.2 test system" WITH "I tested on nested Qubes OS 4.3.2"
- REPLACE "I didn't test on real hardware or run the integration test with templates other than fedora-44-xfce." WITH "I didn't test on real hardware and ran the integration test only with fedora-44-xfce."

### Reader

1. This fixes a firewall bypass in preloaded disposables. If the template’s firewall rules change after a disposable starts, Qubes can still hand it out with the old rules.

2. Users who tighten a disposable template’s firewall while a preloaded disposable is waiting can unknowingly open untrusted content in a disposable that still permits the blocked traffic.

3. `is_preload_outdated()` now compares firewall rules too. The existing request and refresh paths discard stale disposables. The next request gets a current disposable or starts a new one.

4. Firewall rules are copied at creation, and the existing freshness check already handles other differences from the template. Extending that check reuses the existing replacement logic. The text doesn’t explain why firewall changes don’t trigger immediate replacement like property changes do.

5. I’d check whether the comparison handles rule order and expiration correctly, whether a firewall change during startup or handoff can still leave a stale disposable in use, and whether unchanged rules allow normal preload reuse.

6. I would have skimmed these sentences:

   > On Qubes OS 4.3.2 I showed this by putting a `drop` rule first in the disposable template's firewall.

   > The next `qvm-run --dispvm` used the waiting disposable, which still had only `accept` in the firewall qube.

   > All 3 pings beyond the net qube were answered.

   > With this change qubesd discarded it and ran the request in a new disposable.

   > No ping was answered.

   > The first commit fixes the bug; the second adds a unit check in `test_024_is_preload_outdated` and an integration test alongside the others.

7. Yes. I’d want to see how the tests established that the firewall change caused the traffic to stop and that a disposable with unchanged rules still gets reused. The visible description already gives the basic before-and-after result.
