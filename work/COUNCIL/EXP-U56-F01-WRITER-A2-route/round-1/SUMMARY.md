# Council EXP-U56-F01-WRITER-A2-route, round 1 (mail, xen-project/xen), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut xen-fred-eretu-mail.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 41 s |
| reader xen-fred-eretu-mail.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 45 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## xen-fred-eretu-mail.txt

Cut text: `/srv/lanes/council/EXP-U56-F01-WRITER-A2-route/round-1/cut-xen-fred-eretu-mail.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I've already published" WITH "I've published"

### Reader

1. This reports a Xen bug that can expose one PV domain’s page-fault addresses to another, including addresses from dom0. The author reproduced it in Bochs and tested a proposed correction, but hasn't verified it on physical FRED hardware.

2. A 64-bit PV guest can receive a stale fault address belonging to another PV domain that ran on the same physical CPU. Ordinary PV guests can also experience spurious page faults. The report identifies Xen 4.22 on FRED-capable AMD hosts as the supported configuration of concern.

3. The proposed change reverses the direction of one assignment so that Xen copies the current fault’s event data into the guest frame.

4. That matches the surrounding assignments and the existing comment. The emulator tests pass with the assignment reversed, and reverting it brings the failures back.

5. I'd ask whether anyone has confirmed the result on AMD hardware, whether the correction preserves normal exception handling, and whether the cross-domain tests can be run on staging. I'd also want the actual patch before considering a merge.

6. I skimmed these sentences:

   > I've published the finding, its proof and the rest of my audit in a public GitHub repository.

   > Its device model runs as a user-space process in the stub domain.

   > I didn't check whether user space in a PV guest, such as that device model, can reach it through LDT support in the guest kernel.

   > It is at line 2578 of RELEASE-4.22.0 and at line 2552 of staging (63ff34b475b8).

   > Some runs also booted the hypervisor of the Qubes OS R4.4 development package xen-hypervisor-4.22.0-1.18.

   > The guest tests are XTF tests, and the dom0 test adds a small dom0 program.

   > The sources are at the link:

   > The handle_eretu_event() in that build matches the one at 63ff34b475b8.

   > Models used: finding, tests and emulator runs by Claude Opus 5.5, log recheck by Gemini 4 Neon, verification and the dom0 test by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

7. There is no collapsed “Testing and verification” section in this email. I would open one if present. The comparison table and reversal test are the strongest evidence in the report, and the distinction between emulated Intel and untested AMD hardware matters to the security assessment.
