# Council XEN-QI-4-issue, round 1 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 35 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-4-issue/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Also affected: the Qubes OS 4.4 development release" WITH "Also affected: Qubes OS 4.4 development release"
- REPLACE "On both, I confirmed the affected code and the `struct hvm_irq` layout by reading the source only." WITH "On both, I verified the affected code and `struct hvm_irq` layout from source only."
- REPLACE "The attack first needs a QEMU compromise, which I have not shown." WITH "I haven't demonstrated the required QEMU compromise."
- REPLACE "I showed only the crash, not code execution in Xen. I did not run it on Qubes OS." WITH "I showed no code execution in Xen and didn't test on Qubes OS."
- REPLACE "For the user, this means an HVM qube that takes over QEMU in its stub domain could crash the whole host." WITH "An HVM qube that takes over QEMU in its stub domain could crash the whole host."
- REPLACE "The trace of the run is here:" WITH "Trace:"
- DELETE "In the run, "
- REPLACE "As of 21 Dec, nobody has replied to either." WITH "Neither had a reply by 21 Dec."
- REPLACE "Reference patch (with it, the bind fails with `-EINVAL` and Xen keeps running):" WITH "Reference patch (the bind returns `-EINVAL` and Xen keeps running):"

### Reader

1. A compromised QEMU stub domain can corrupt Xen memory and potentially crash the host when its HVM qube has a PCI device. The report demonstrates the crash on upstream Xen and identifies the same affected code in Qubes OS 4.3 and 4.4 development builds.

2. Users running HVM qubes with PCI passthrough, including the default `sys-net` and `sys-usb` configurations, could lose the entire host if an attacker first compromises the stub domain’s QEMU. That initial compromise wasn't demonstrated.

3. The reference patch rejects invalid interrupt bindings with `-EINVAL` instead of accepting them and allowing subsequent memory corruption.

4. Xen already states the valid ranges in an assertion, but release builds omit it. Rejecting invalid values at bind time prevents Xen from storing them in the first place.

5. I'd ask whether the failure has been reproduced with an actual Qubes PV stub domain and the shipped Xen package. I'd also check that valid PCI interrupt bindings still work after the fix and whether the reporter wants Qubes to backport it or simply track upstream.

6. I would have skimmed these sentences:

   > An HVM qube that takes over QEMU in its stub domain could crash the whole host.

   > This code is the same in xen.git staging 4d908c5ec8 (18 Dec), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179.

   > Written with AI assistance: AI tools analysed the code, ran the test on upstream Xen and wrote the reference patch, and Claude Opus 5.5 wrote this text with a review by GPT 6.3 Astra.

7. There is no “Testing and verification” section. I'd open the linked trace because the distinction between the upstream test environment and the shipped Qubes configuration matters to triage.
