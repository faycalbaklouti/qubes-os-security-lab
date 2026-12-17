# Council EXP-U71-ver-fred-pv-ibpb-entry, round 3 (mail, xen-project/xen), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut xen-fred-ibpb-entry-mail.txt: openai/gpt-6.3-astra | 7 cuts applied, 7 not found | - | - | 187 s |
| reader xen-fred-ibpb-entry-mail.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 89 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## xen-fred-ibpb-entry-mail.txt

Cut text: `/srv/lanes/council/EXP-U71-ver-fred-pv-ibpb-entry/round-3/cut-xen-fred-ibpb-entry-mail.txt` (7 cuts applied, 7 not found in the text).

### Cuts

- REPLACE "Xen never issues IBPB for PV guests when it uses FRED and boots with" WITH "Xen issues no IBPB for PV guests with FRED and"
- REPLACE "With FRED, entries from and exits to PV guests skip" WITH "The FRED entry and exit paths for PV guests skip"
- REPLACE "The same documentation" WITH "It"
- REPLACE "From reading the code, I expect the same result on AMD" WITH "The code suggests the same result on AMD"
- REPLACE "The FRED paths are the same for every vendor" WITH "All vendors share the FRED paths"
- DELETE ", as the table below shows"
- DELETE "The plain spec-ctrl=ibpb-entry covers dom0 too."

### Reader

1. Xen reports that branch prediction barriers are enabled for PV guests, but the FRED entry path skips them. With `spec-ctrl=ibpb-entry`, Xen also disables the barriers on context switches, leaving neither protection in place. The report demonstrates the missing entry barriers in an emulator, not a data leak.

2. An unprivileged PV guest could attempt branch target injection against the next domain on the same CPU, including dom0. The report identifies AMD hosts running Xen 4.22 with FRED and `spec-ctrl=ibpb-entry` as the main concern. Whether default configurations are affected remains unverified.

3. There is no patch. The author proposes making FRED run the same PV speculation mitigations as the IDT paths. As an interim measure, they suggest retaining IBPB on context switches and correcting the advertised mitigations.

4. Xen disables context-switch IBPB on the assumption that entry barriers already provide protection. Restoring the missing entry and exit actions would make that assumption valid again. Retaining context-switch IBPB would address the immediate gap without fixing the other skipped actions.

5. I'd ask for confirmation on supported AMD hardware, including which mitigations Xen selects by default. I'd also want direct measurements of context-switch IBPB and before-and-after results for the proposed fix. The proof link still reads `PROOF_URL`.

6. I skimmed these sentences:

   > The rest of my audit is in the same public GitHub repository.

   > The entry path came with 0e9cc04453fc ("x86/traps: Introduce FRED entrypoints").

   > The exit path came with 87cfcbe9f0b5 ("x86/pv: Guest exception handling in FRED mode").

   > This is a different bug from the other FRED report I sent on 17 December, "x86/fred: #PF on ERETU can leak other domains' fault addresses to PV guests".

7. Yes. The distinction between what was measured on an emulated Intel CPU and what was inferred for supported AMD hosts matters to the security assessment. The rendered mail already shows the test results and limitations inline; there is no collapsed “Testing and verification” section to open.
