# Council XEN-QI-4-issue, round 3 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 28 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-4-issue/round-3/cut-body.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Also affected: Qubes OS 4.4 development" WITH "Also affected: 4.4 development"
- REPLACE "The release builds Qubes ships" WITH "Qubes release builds"
- REPLACE "Both functions behave this way in" WITH "Both behave this way in"
- REPLACE "I reported it to security@xenproject.org on 10 Dec and posted it on xen-devel on 11 Dec (msg00879). Neither had a reply by 21 Dec." WITH "I reported it to security@xenproject.org on 10 Dec and xen-devel on 11 Dec (msg00879). Neither had a reply by 21 Dec."

### Reader

1. A compromised QEMU stub domain serving an HVM qube with PCI passthrough can corrupt Xen memory and crash the host. The report demonstrates the corruption on upstream Xen, not on Qubes OS, and assumes QEMU is already compromised.

2. Xen accepts invalid interrupt bindings in release builds. Subsequent guest interrupts can corrupt hypervisor memory, affecting the entire host. Users running PCI-equipped HVM qubes, including the default `sys-net` and `sys-usb`, are potentially affected.

3. The reference patch rejects out-of-range bindings with `-EINVAL`, and Xen keeps running. There is no Qubes PR to merge here.

4. The existing bounds check is an assertion that release builds omit. Rejecting invalid values at bind time prevents Xen from storing them in the first place.

5. I'd ask whether a stock Qubes PV stub domain has the same effective permissions as the PVH test domain. I'd also want confirmation on a shipped Qubes build, a normal PCI passthrough regression check, and clarification of what action Qubes maintainers are being asked to take while upstream is pending.

6. I would have skimmed or skipped:

   - “An HVM qube that compromises its stub domain's QEMU could crash the host.”
   - “Both behave this way in xen.git staging 4d908c5ec8 (18 Dec), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179.”
   - “Neither had a reply by 21 Dec.”
   - “Written with AI assistance: AI tools analysed the code, ran the test on upstream Xen and wrote the reference patch, and Claude Opus 5.5 wrote this text with a review by GPT 6.3 Astra.”

7. There is no “Testing and verification” section to open. I would follow the trace link because the distinction between the upstream test environment and a stock Qubes installation matters to triage.
