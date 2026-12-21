# Council XEN-QI-8-issue, round 2 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-8-issue/round-2/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The kernel of an HVM qube" WITH "An HVM qube's kernel"
- REPLACE "The default `sys-net` and `sys-usb` are two-vCPU HVM qubes, and so are Windows qubes." WITH "The default `sys-net` and `sys-usb` and Windows qubes are two-vCPU HVMs."
- REPLACE "Tests ran on upstream Xen under KVM. On Qubes OS, only the source was checked." WITH "Tests ran on upstream Xen under KVM. Qubes OS checks were source-only."
- REPLACE "The host keeps running regardless of how a qube's kernel uses its emulated PIC." WITH "The host keeps running however a qube's kernel uses its emulated PIC."
- REPLACE "and the whole host panics:" WITH "and the host panics:"
- REPLACE "The Xen security team received and acknowledged the public report without a patch on 16 Dec." WITH "The Xen security team acknowledged the public report without a patch on 16 Dec."
- REPLACE "No advisory or fix is public as of 21 Dec (the newest XSA is XSA-552 of 15 Dec)." WITH "As of 21 Dec, no advisory or fix is public (latest: XSA-552, 15 Dec)."
- REPLACE "Whether Qubes HVMs have that serial port is unverified." WITH "That port is unconfirmed on Qubes HVMs."

### Reader

1. An HVM qube with two vCPUs can trigger a race in Xen’s emulated interrupt controller and crash the entire host. The crash was reproduced on upstream Xen under KVM, but not on Qubes OS itself.

2. A malicious or compromised HVM kernel can bring down every qube on the host. Default `sys-net`, `sys-usb` and Windows qubes have the relevant CPU configuration, but the serial port used in the test is unconfirmed on Qubes.

3. The tested Xen change checks and clears the PIC poll flag under the vPIC lock. The modified build survived one million iterations. No public fix is available according to the report.

4. The current code clears the flag without holding the lock, and neither does its caller. Taking the lock prevents concurrent access to that state.

5. Can this be reproduced on a stock Qubes installation with its default HVM device configuration? Is Xen handling the fix upstream, and does Qubes need to do anything beyond tracking it?

6. I would have skimmed these sentences:

   > The same unlocked code is in xen.git staging 4d908c5ec8 (18 Dec), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179, and no Qubes patch changes it.

   > As of 21 Dec, no advisory or fix is public (latest: XSA-552, 15 Dec).

   > Written with AI assistance: AI agents ran the tests on the proof page and checked the Xen source, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra reviewed it.

7. There is no “Testing and verification” section to open. I would follow the proof link to check how closely the tested guest configuration matches a default Qubes HVM.
