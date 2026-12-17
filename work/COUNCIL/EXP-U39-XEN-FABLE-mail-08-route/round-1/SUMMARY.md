# Council EXP-U39-XEN-FABLE-mail-08-route, round 1 (mail, xen-project/xen), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut mail-08-msix-desc-free-race.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 29 s |
| reader mail-08-msix-desc-free-race.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## mail-08-msix-desc-free-race.txt

Cut text: `/srv/lanes/council/EXP-U39-XEN-FABLE-mail-08-route/round-1/cut-mail-08-msix-desc-free-race.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "My whole tracker repository on GitHub" WITH "My GitHub tracker"

### Reader

1. An HVM guest with a passed-through MSI-X device can crash the entire Xen host. The report attributes the crash to a race between reading the device’s interrupt descriptors and freeing them.

2. Xen can access a descriptor that has already been removed, causing a hypervisor panic that takes down every domain on the host. The report identifies x86 hosts using MSI-X passthrough, including default Qubes OS installations. It demonstrates a crash, not further compromise.

3. There’s no patch in the mail. The experimental build defers freeing descriptors until existing readers have finished. The report says two related write-side issues remain unresolved.

4. Xen already uses RCU to protect the lifetime of related MSI-X table entries. The proposed approach applies the same principle to descriptors.

5. I’d want to see a complete patch, evidence that it addresses both outstanding write-side concerns, and regression results for normal MSI-X operation. I’d also distinguish the versions tested from those compared only by source inspection.

6. I skimmed or would have skipped these sentences:

   > My GitHub tracker is already public, including this finding and the proof page above.

   > "..." marks lines left out.

   > The unlocked walk dates from a35137373aa9 (2013, first in 4.4).

   > The walk has had its current form since 43147e03e8f4 (2015, first in 4.6).

   > Models used: finding by Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, verification and tests by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

   > Written with AI assistance.

7. There’s no collapsed “Testing and verification” section in this mail. I’d open the linked proof page because the experimental change is incomplete, and the distinction between reproducing the crash and establishing that a fix works matters here.
