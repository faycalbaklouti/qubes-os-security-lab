# Council XEN-QI-8-issue, round 3 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-8-issue/round-3/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "crash the whole host" WITH "crash the host"
- REPLACE "and so are Windows qubes" WITH "as are Windows qubes"
- DELETE "the script "
- REPLACE "panicked in 2 of 2 runs, within a minute," WITH "panicked within a minute in both runs,"
- REPLACE "before it calls" WITH "before calling"
- REPLACE "survived 1,000,000 iterations of the race" WITH "survived 1,000,000 race iterations"
- REPLACE "in the guest's configuration" WITH "in the guest configuration"

### Reader

1. An HVM qube with two vCPUs may be able to crash the entire host through a race in Xen’s emulated interrupt controller. The crash was reproduced on upstream Xen under KVM, but not on Qubes OS itself.

2. A malicious or compromised HVM kernel can trigger a Xen panic, taking down every qube on the host. Potentially affected configurations include `sys-net`, `sys-usb` and Windows qubes. Whether they expose the interrupt source used in the test is unconfirmed.

3. The experimental fix tests and clears the PIC poll flag under the existing vPIC lock. This is a bug report, not a proposed Qubes patch.

4. The current code accesses the flag without holding the lock, allowing concurrent access from two vCPUs. The modified Xen build survived a million race iterations.

5. Can the crash be reproduced on a stock Qubes HVM without changing its device configuration? Has Xen upstream confirmed the diagnosis, and is there a fix Qubes should track?

6. I would have skimmed these sentences:

   > The same unlocked code is in xen.git staging 4d908c5ec8 (18 Dec), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179, and no Qubes patch changes it.

   > As of 21 Dec, no advisory or fix is public (latest: XSA-552, 15 Dec).

   > Written with AI assistance: AI agents ran the tests on the proof page and checked the Xen source, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra reviewed it.

7. There is no “Testing and verification” section. I would open the linked proof page to understand how closely the tested guest configuration matches a stock Qubes HVM.
