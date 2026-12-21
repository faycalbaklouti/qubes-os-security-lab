# Council XEN-QI-4-issue-body, round 2 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-4-issue-body/round-2/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "For both, I checked only the source for the affected code and `struct hvm_irq` layout." WITH "For both, I checked the affected code and `struct hvm_irq` layout in source only."
- REPLACE "A stub domain whose QEMU is compromised" WITH "A stub domain with compromised QEMU"
- REPLACE "PCI passthrough is the default for `sys-net` and `sys-usb`." WITH "`sys-net` and `sys-usb` use PCI passthrough by default."
- REPLACE "Neither had a reply by 21 Dec." WITH "No replies by 21 Dec."
- REPLACE "Xen's contributor guide (section 5.1 of `AGENTS.md` in xen.git staging)" WITH "Xen's contributor guide (xen.git staging, `AGENTS.md` §5.1)"
- REPLACE "Observed trace (decisive lines; full log on the proof page)" WITH "Trace excerpt (full log on the proof page)"

### Reader

1. A compromised QEMU stub domain serving an HVM qube with PCI passthrough can corrupt Xen’s memory and potentially crash the host. The reporter reproduced the crash on upstream Xen and identified the affected code in Qubes OS 4.3 and 4.4 development, but didn’t reproduce it on Qubes OS.

2. Users running HVM qubes with PCI passthrough, including the default `sys-net` and `sys-usb` configurations, could suffer a host crash if the qube first compromises its QEMU stub domain. That initial compromise wasn’t demonstrated.

3. The reference patch rejects invalid interrupt bindings with `-EINVAL` instead of accepting them and allowing subsequent memory corruption.

4. Release builds omit the assertion that checks the permitted ranges. Rejecting invalid values when Xen receives them prevents it from storing them in the first place.

5. I’d ask whether the actual Qubes stub domain has the same permissions as the test domain, whether the fix was tested on either affected Qubes release, and whether valid PCI passthrough interrupts still work.

6. I would have skimmed these sentences:

   - “This crosses the stub domain's isolation boundary into Xen.”
   - “An HVM qube that compromises its stub domain's QEMU could crash the host.”
   - “Both behave this way in xen.git staging 4d908c5ec8 (18 Dec), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179.”
   - “No replies by 21 Dec.”
   - “Written with AI assistance: AI tools analysed the code, ran the test on upstream Xen and wrote the reference patch, and Claude Opus 5.5 wrote this text with a review by GPT 6.3 Astra.”

7. There’s no “Testing and verification” section. I would open “Trace excerpt” and follow the proof link to understand how closely the test environment matches Qubes and what evidence supports the reference patch.
