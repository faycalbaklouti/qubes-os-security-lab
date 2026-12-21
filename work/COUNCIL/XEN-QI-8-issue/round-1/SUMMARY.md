# Council XEN-QI-8-issue, round 1 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 38 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-8-issue/round-1/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The kernel of an HVM qube can race Xen's emulated 8259A PIC from two vCPUs and make Xen panic, which takes down the whole host." WITH "An HVM qube's kernel can race Xen's emulated 8259A PIC from two vCPUs and crash the whole host."
- REPLACE "The default `sys-net` and `sys-usb` are HVM qubes with two vCPUs, and so are Windows qubes." WITH "The default `sys-net`, `sys-usb` and Windows qubes are two-vCPU HVMs."
- REPLACE "The tests ran on upstream Xen nested under KVM, not on Qubes OS, where the bug is known from the source only." WITH "Tests ran on upstream Xen under KVM. On Qubes OS, only the source was checked."
- REPLACE "No security impact demonstrated: the effect is a host crash, and Qubes OS doesn't count denial of service as a security issue." WITH "No security impact demonstrated: Qubes OS doesn't classify denial of service as a security issue."
- DELETE "For the user, a compromised net qube or USB qube can crash the whole system."
- REPLACE "The full commands and logs are on the proof page:" WITH "Full commands and logs:"
- REPLACE "The host keeps running, whatever a qube's kernel does with its emulated PIC." WITH "The host keeps running regardless of how a qube's kernel uses its emulated PIC."
- REPLACE "The Xen security team has had a public report without a patch since 16 Dec and acknowledged it the same day." WITH "The Xen security team received and acknowledged the public report without a patch on 16 Dec."
- REPLACE "Under Xen's own rules a host crash that an unprivileged guest can trigger is a security issue, so an XSA is possible." WITH "Xen treats host crashes triggered by unprivileged guests as security issues, so an XSA is possible."
- REPLACE "Other interrupt sources weren't tested, and it wasn't checked whether Qubes HVM qubes have that serial port." WITH "Other interrupt sources weren't tested. Whether Qubes HVMs have that serial port is unverified."

### Reader

1. A two-vCPU HVM guest can crash the entire host by racing Xen’s emulated interrupt controller. The crash was reproduced on upstream Xen under KVM, but not on Qubes OS itself.

2. A malicious or compromised HVM kernel can bring down the host and all its qubes. The report names `sys-net`, `sys-usb` and Windows qubes as potential triggers, but doesn’t establish whether their default configurations expose the serial port used in the test.

3. The experimental fix tests and clears the PIC poll flag while holding the vPIC lock. There’s no patch proposed for Qubes OS.

4. The existing read path clears the flag without holding the lock, allowing concurrent access from two vCPUs. The modified Xen build survived one million iterations of the race.

5. Does a default Qubes HVM expose the interrupt source used in the test? Has the crash been reproduced on a shipping Qubes Xen build? I’d also check whether upstream Xen is preparing a fix before considering a downstream patch.

6. I would have skimmed these sentences:

   > The same unlocked code is in xen.git staging 4d908c5ec8 (18 Dec), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179, and no Qubes patch changes it.

   > No advisory or fix is public as of 21 Dec (the newest XSA is XSA-552 of 15 Dec).

   > Written with AI assistance: AI agents ran the tests on the proof page and checked the Xen source, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra reviewed it.

7. There’s no “Testing and verification” fold. I’d open the linked proof page to check how closely the tested guest configuration matches a default Qubes HVM.
