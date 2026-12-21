# Council XEN-QI-4-issue, round 2 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 40 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-4-issue/round-2/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Also affected: Qubes OS 4.4 development release (Xen 4.22.0-1)." WITH "Also affected: Qubes OS 4.4 development (Xen 4.22.0-1)."
- REPLACE "On both, I verified the affected code and `struct hvm_irq` layout from source only." WITH "For both, I checked only the source for the affected code and `struct hvm_irq` layout."
- REPLACE "The only range check is an `ASSERT`, which release builds compile out, and Qubes ships release builds." WITH "The release builds Qubes ships omit the only range check, an `ASSERT`."
- REPLACE "Xen died with a fatal `#GP`." WITH "Xen hit a fatal `#GP`."
- REPLACE "An HVM qube that takes over QEMU in its stub domain could crash the whole host." WITH "An HVM qube that compromises its stub domain's QEMU could crash the host."
- REPLACE "In the test, this crashed Xen with a fatal `#GP` in `hvm_dpci_eoi`." WITH "The test crashed Xen with a fatal `#GP` in `hvm_dpci_eoi`."
- REPLACE "This code is the same in" WITH "The code is identical in"
- REPLACE "treats bugs that need the privileges a stub domain has over its target as ordinary bugs to fix in public." WITH "treats bugs requiring a stub domain's privileges over its target as ordinary bugs to fix in public."

### Reader

1. A compromised QEMU stub domain can corrupt Xen’s memory when its HVM qube has a PCI device. The author demonstrated a host crash on upstream Xen, but checked only the source on Qubes OS.

2. Users running HVM qubes with PCI passthrough, including the default `sys-net` and `sys-usb` configurations, could lose the whole host if an attacker first compromises the corresponding QEMU stub domain. That initial compromise wasn’t demonstrated.

3. The reference patch rejects out-of-range PCI device and INTx values with `-EINVAL` when binding the interrupt.

4. The existing range check is an assertion that release builds omit. Rejecting invalid values at bind time keeps them out of the interrupt handling path.

5. Can this be reproduced with the shipped Qubes Xen build and a PV stub domain? Does the patch preserve normal PCI interrupt handling? Is the request for Qubes to carry a downstream fix or track an upstream resolution?

6. I would have skimmed these sentences:

   > The code is identical in xen.git staging 4d908c5ec8 (18 Dec), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179.

   > I reported it to security@xenproject.org on 10 Dec and posted it on xen-devel on 11 Dec (msg00879).

   > Neither had a reply by 21 Dec.

   > Written with AI assistance: AI tools analysed the code, ran the test on upstream Xen and wrote the reference patch, and Claude Opus 5.5 wrote this text with a review by GPT 6.3 Astra.

7. There’s no “Testing and verification” section to open. I’d follow the trace link because the difference between the upstream test environment and the shipped Qubes configuration matters to triage.
