# Council XEN-QI-X0020-issue, round 3 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 36 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 28 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-X0020-issue/round-3/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- DELETE "the end of "
- REPLACE "a Qubes OS R4.4 development install nested in KVM" WITH "R4.4 nested in KVM"
- REPLACE "The proof page has the console logs of the recorded test, but not its source." WITH "The proof page has the test's console logs but not its source."
- DELETE "The test did this:"
- DELETE "The bug is in upstream Xen."
- REPLACE "on 21 December, so this issue tracks" WITH "that day, so this issue tracks"
- REPLACE "Observed trace (decisive lines; full logs on the proof page)" WITH "Observed trace (full logs on the proof page)"

### Reader

1. This tracks a Xen page-table bug that lets a compromised qube make the hypervisor read beyond its page table. The test confirmed the out-of-bounds read, but not access to another qube’s memory or a Xen crash.

2. Xen can read eight bytes from an adjacent host memory frame without checking its ownership. HVM and PVH qubes have the required CPU feature by default. The report confirms the behavior on R4.4 development, but not on a running R4.3 system.

3. Not stated. This is a tracking issue, not a proposed fix.

4. The bug is in upstream Xen. The issue tracks the upstream fix and security advisory for Qubes OS.

5. Has Xen confirmed the report? Which Qubes releases need an update? Can maintainers independently reproduce the result given that the test source isn't published?

6. I would have skimmed these sentences:

   > Neither can be ruled out.

   > Xen staging, master, stable-4.19 through stable-4.22 and releases 4.19.6, 4.22.0 and 4.22.1 share this code.

   > Written with AI assistance: Gemini 4 Neon found the bug, Claude Opus 5.5 with Gemini fallbacks verified it and ran the test, Claude Opus 5.5 wrote this text and GPT 6.3 Astra reviewed it, and no person checked it by hand.

7. There’s no “Testing and verification” section. I would open “Observed trace” to see what supports the reported read and where the evidence stops.

## title.txt

Cut text: `/srv/lanes/council/XEN-QI-X0020-issue/round-3/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. A qube using 32-bit PAE can cause Xen to read beyond the page containing its page table. The title flags this as a medium-priority security issue.

2. Xen reads outside the page table page when a qube uses 32-bit PAE. The consequences for users or other qubes are not stated.

3. Not stated.

4. Not stated.

5. Which Qubes configurations are affected? What was the observed consequence of the out-of-bounds read, and what evidence supports the security classification?

6. None.

7. Yes. I'd want to see evidence of the read and its impact on a running Qubes system. No such section is visible in the supplied text.
