# Council XEN-QI-2-issue, round 3 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-2-issue/round-3/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- DELETE "On R4.3, the 4.19.6 build has the same error path in its disassembly."
- DELETE "So once QEMU in a qube's stub domain is compromised, the qube keeps a read-write mapping of a freed page."
- DELETE "These run on upstream Xen staging."
- REPLACE "The guest's page count drops from 32752 to 32751, and GFN `0xfeff0` stays mapped as RAM (`HVMMEM_ram_rw`) in the guest." WITH "The guest's page count drops from 32752 to 32751, and GFN `0xfeff0` stays mapped as RAM (`HVMMEM_ram_rw`)."
- REPLACE "As of 21 December, there's no upstream fix or XSA for this bug." WITH "As of 21 December, there's no upstream fix or XSA."

### Reader

1. A compromised QEMU stub domain can make Xen free a page while the HVM qube retains a writable mapping to it. The report demonstrates the stale mapping on upstream Xen, but not cross-qube memory access through this particular bug.

2. Users running HVM qubes, including default installations with sys-net and sys-usb, could be affected if their QEMU stub domain is compromised. If Xen reassigns the page, the original qube may retain access to another domain’s memory. Neither the initial compromise nor that subsequent access was demonstrated.

3. Not stated. This is a bug report, not a proposed fix.

4. Not stated for a fix. The reason for tracking it separately is that #11325 involves a different root cause, and Xen may not issue an XSA for this one.

5. I’d ask whether the failure reproduces on a shipped Qubes Xen package with the permissions of an actual Qubes stub domain. I’d also ask what action the reporter wants Qubes maintainers to take while upstream has no fix.

6. I would have skimmed these sentences:

   > The same code is in stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179.

   > I reported it to the Xen security team on 16 December, without a patch, and the team acknowledged receipt that day.

   > Written with AI assistance: AI ran the tests and checked the R4.3 code, and Claude Opus 5.5 wrote this text, reviewed by GPT 6.3 Astra.

7. There’s no “Testing and verification” section to open. I’d follow the first proof link to understand what the test actually established and how closely its setup matches a Qubes stub domain.
