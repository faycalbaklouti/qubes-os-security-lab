# Council XEN-QI-15-issue, round 2 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 38 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 24 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-15-issue/round-2/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The PV domain can be a qube switched to PV mode (not the default) or a PV stub domain." WITH "This can be a qube switched to PV mode (not the default) or a PV stub domain."
- REPLACE "In R4.4, dom0 and the stub domains also run in PV mode, so their addresses can leak." WITH "In R4.4, dom0 and stub domains run in PV mode."
- REPLACE "On Intel it is opt-in with `fred=1`, and Xen calls it a tech preview there, so few machines use FRED today." WITH "On Intel, FRED is opt-in (`fred=1`) and Xen calls it a tech preview, so few machines use it today."
- REPLACE "The four lines after it copy from `regs` to `gregs`." WITH "The next four lines copy from `regs` to `gregs`."
- REPLACE "Workaround: add `fred=0` to the Xen command line. Xen then uses IDT delivery. In that mode, stock 4.22.0 leaked no addresses in any of the four tests." WITH "Workaround: add `fred=0` to the Xen command line to use IDT delivery. Stock 4.22.0 then leaked no addresses in any of the four tests."
- REPLACE "I also didn't test whether user space in a PV guest, such as the device model, can reach this code path." WITH "I didn't test whether PV guest user space, including the device model, can reach this path."

### Reader

1. Xen 4.22 running with FRED can leak page-fault addresses from dom0 and other PV domains to an unprivileged PV guest. The report concerns Qubes R4.4 development, not R4.3. The leak was demonstrated in Bochs, not on physical hardware.

2. An attacker controlling a 64-bit PV guest kernel can learn kernel and user-space addresses from other PV domains that entered Xen from ring 3 on the same physical CPU. Memory contents aren't disclosed. Ordinary qubes aren't PV by default, but dom0 and stub domains are.

3. No patch is proposed for merging here. A test build reversed one assignment in Xen's FRED event handler and stopped the observed leak. Disabling FRED is the suggested workaround.

4. The assignment copies event data in the opposite direction from the four assignments immediately following it. Reversing it made the stock Xen test pass.

5. I'd ask whether the corrected R4.4 hypervisor passes the same cross-domain test, whether the result holds on real FRED hardware, and whether controlling a stub domain's device model is sufficient without guest kernel control. I'd also ask what the remaining 32 non-zero returns on R4.4 contained, if known.

6. I would have skimmed these sentences:

   > This breaks domain isolation.

   > The precondition is Xen 4.22 with FRED in use.

   > It runs Xen in Bochs (commit 1a795b1c94c3, `wildcat_lake` model) with `scripts/bochs-xdom-run.sh`, `scripts/bochs-batch-xdom.sh` and `verification/scripts/run_dom0v2_matrix.sh`.

   > The tests are XTF PV guests plus a small dom0 program: `pv-ldt-return`, `pv-ldt-return-2vcpu`, `pv-ldt-return-xdom`, `pv-fred-leak-probe` and `dom0-victim`.

   > The same line is in staging at 4d908c5ec8, stable-4.22 at 59e7e39179 and stable-4.21 at 5304bfb157.

   > Written with AI assistance: AI agents ran the emulator tests and checked these facts against the Xen sources, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra reviewed it.

7. There is no “Testing and verification” fold in the rendered issue. I'd open the linked proof page to check how the leaked addresses were attributed to dom0 and which tests covered the proposed correction rather than the workaround.

## title.txt

Cut text: `/srv/lanes/council/XEN-QI-15-issue/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. A PV domain can receive page-fault addresses belonging to other domains on Qubes OS 4.4 with FRED. The report describes a low-priority security issue involving information crossing domain boundaries.

2. Other domains’ page-fault addresses can be disclosed to a PV domain on affected R4.4 systems with FRED.

3. not stated

4. not stated

5. Is FRED enabled by default on affected hardware? Which domains can receive the addresses, and what evidence confirms they belong to another domain?

6. None. I read the entire title.

7. Yes, if available. I’d want to see evidence of cross-domain disclosure on a live Qubes system. No such section is visible here.
