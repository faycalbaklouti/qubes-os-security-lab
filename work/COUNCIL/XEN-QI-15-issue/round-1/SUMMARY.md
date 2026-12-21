# Council XEN-QI-15-issue, round 1 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 24 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-15-issue/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Someone who controls the kernel of an unprivileged 64-bit PV domain can receive page-fault addresses of dom0 and other PV domains on the same physical CPU." WITH "An unprivileged 64-bit PV domain with a malicious kernel can receive kernel and user-space page-fault addresses from dom0 and other PV domains on the same physical CPU."
- REPLACE "The guest gets the addresses but not the memory contents. It only gets them from domains that entered Xen from ring 3 on that CPU." WITH "Only addresses leak, not memory contents, and only from domains that entered Xen from ring 3 on that CPU."
- DELETE "The precondition is Xen 4.22 with FRED in use."
- REPLACE "I showed the leak in the Bochs emulator with FRED on an Intel CPU model. With stock Xen 4.22.0, an unprivileged PV guest received 12 dom0 page-fault addresses in 250,000 returns. The R4.4 development hypervisor leaked too." WITH "In Bochs with FRED on an Intel CPU model, the guest received dom0 addresses with both stock Xen 4.22.0 and the R4.4 development hypervisor."
- DELETE "On R4.4 machines that use FRED, a PV qube or stub domain with a malicious kernel can learn kernel and user-space page-fault addresses of dom0 and other PV domains."
- REPLACE "The PV guest receives no page-fault addresses from other domains, as with `fred=0`, where stock Xen 4.22.0 leaked nothing." WITH "The PV guest receives no page-fault addresses from other domains."
- REPLACE "The R4.4 development hypervisor returned a non-zero value in 64 of 250,000 returns, and all 32 recorded values were dom0 addresses." WITH "On the R4.4 development hypervisor, 64 of 250,000 returns were non-zero. All 32 recorded values were dom0 addresses."
- REPLACE "I sent a report without a patch to security@xenproject.org on 17 Dec, and it was public from the start. It had no acknowledgement as of 21 Dec." WITH "I sent a patchless report to security@xenproject.org on 17 Dec. It was public from the start and unacknowledged as of 21 Dec."
- REPLACE "With the R4.4 development hypervisor and `fred=0`, I ran only the one-vCPU and two-vCPU tests, and both passed." WITH "On R4.4 with `fred=0`, only the one-vCPU and two-vCPU tests ran. Both passed."

### Reader

1. A malicious 64-bit PV guest can learn page-fault addresses belonging to dom0 or other PV domains when Xen uses FRED. The report demonstrates the leak in an emulator using the R4.4 development hypervisor. R4.3 is unaffected.

2. Users running R4.4 development with FRED enabled risk disclosing kernel and user-space addresses across domains sharing a physical CPU. The attacker needs control of a PV guest kernel. Memory contents aren't disclosed.

3. The reporter reversed one assignment in a test build of Xen 4.22.0, which stopped the observed leak. No upstream fix or Qubes PR is presented.

4. The assignment copies event data in the opposite direction from the four assignments that follow it.

5. I'd ask whether the fix was tested on the R4.4 development hypervisor itself, whether the result holds on real FRED hardware, and whether the remaining 32 nonzero returns were identified. I'd also check whether Xen upstream has responded before deciding what Qubes should carry.

6. I would have skimmed these sentences:

   > It runs Xen in Bochs (commit 1a795b1c94c3, `wildcat_lake` model) with `scripts/bochs-xdom-run.sh`, `scripts/bochs-batch-xdom.sh` and `verification/scripts/run_dom0v2_matrix.sh`.

   > The tests are XTF PV guests plus a small dom0 program: `pv-ldt-return`, `pv-ldt-return-2vcpu`, `pv-ldt-return-xdom`, `pv-fred-leak-probe` and `dom0-victim`.

   > The same line is in staging at 4d908c5ec8, stable-4.22 at 59e7e39179 and stable-4.21 at 5304bfb157.

   > Written with AI assistance: AI agents ran the emulator tests and checked these facts against the Xen sources, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra reviewed it.

7. There is no “Testing and verification” fold in the rendered issue. I'd open the linked proof page because the isolation claim rests on experimental FRED emulation, and the distinction between the stock Xen and R4.4 results matters.

## title.txt

Cut text: `/srv/lanes/council/XEN-QI-15-issue/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. A PV domain can learn addresses involved in page faults in other domains. The title identifies Qubes OS 4.4 with FRED as the affected configuration.

2. Page-fault addresses can leak across domain boundaries, exposing information about other domains to a PV domain.

3. Not stated.

4. Not stated.

5. Which systems enable FRED by default? Has the disclosure been reproduced on Qubes OS 4.4, and what evidence supports the low priority?

6. None. I read the entire title.

7. Yes. I'd want to see evidence that the addresses came from another domain. No such section is visible here.
