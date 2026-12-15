# Check of Jan Beulich's reply on the VT-d RFC thread

Jan's mail: "Re: [RFC PATCH 0/2] VT-d: walk all fault registers and stop RMRR scope walks at the end",
Mon, 14 Dec 2026 10:57 +0100, Message-ID `<c822ed52-ed27-4331-9a6f-3371bd00fd97@suse.com>`,
archive https://lists.xen.org/archives/html/xen-devel/2026-12/msg00976.html

Code base for every file:line below: xen.git `staging` at
`8deb1ca947a01c1c2117a6a5736efb4e29046ac7` (2026-12-14 09:25:51 +0100, "x86emul: ARPL register form
doesn't access (write) memory"), fresh clone from xenbits on aws2 on 14 Dec. The verbatim lines are in
`evidence/staging-8deb1ca947a0-lines.txt`. The list-archive excerpts are in `evidence/archive-excerpts-2026-12.txt`.

## What his mail contains

Jan makes no comment on the code of either patch. He makes three points:

| # | Jan's point | Verdict | Main evidence |
|---|---|---|---|
| 1 | Our RFCs don't say what comments we want; "There are no specific questions afaics." | Correct | Scan of our 36 December RFC mails (below) |
| 2 | 2/2 "didn't make it to my inbox, nor to the list archives"; maybe held in moderation | Right that it is missing; the cause is ours, not moderation: Proton refused it at SMTP time | tracker `ops/completion-2026-12-12/ACTIONS.md:420`, `JUDGE-QUEUE/held/XKe2e2-xen-xen-vtd-fault-regs-rmrr.md`, archive index |
| 3 | "We're going to need to figure out whether / how we can take such contributions." | Not a technical claim. The project's own rules explain the problem, and Roger said the same on 11 Dec | `docs/process/sending-patches.pandoc:209-219`, `CONTRIBUTING:65-71`, `AGENTS.md:30-37`, archive msg00788, msg00800 |

Because he raised nothing technical, no v2 is warranted (see the end). The reply still asks whether patch 1
is right, so our own claims about both patches were re-checked on current staging.

## Point 1: no specific questions

Scan of the 36 original (non-reply) RFC mails we sent to xen-devel in December 2026, taken from the archive
on 14 Dec (`evidence/archive-excerpts-2026-12.txt`, section "question lines"):

- 20 mails ask nothing at all. That includes this series' 0/2 (msg00926) and 1/2 (msg00927), and the 18
  earlier RFCs msg00784 to msg00886.
- 15 mails ask only one question: whether someone would take the patch over and sign it off under their
  own name.
- 1 mail, the vhpet RFC of 13 Dec (msg00936), also asks a technical question: "Open question: ... Should
  it, or is there a better single place to keep the count balanced?"

So Jan's description is accurate for everything he is likely to have looked at. The reply concedes it,
says why we use RFC (no Signed-off-by possible), and asks two specific questions.

## Point 2: 2/2 missing from his inbox and the archive

- Tracker `ops/completion-2026-12-12/ACTIONS.md:420` (tracker commit `1c1f4a9e9728`, 14 Dec 08:41 UTC):
  "2026-12-12 21:18 UTC mail (PARTIAL, Proton 554 on 2/2) ... 2/2 refused by Proton SMTP 554 [2011]
  sending limit, not sent".
- `JUDGE-QUEUE/held/XKe2e2-xen-xen-vtd-fault-regs-rmrr.md`: "Proton answered SMTP 554 "[2011] Sending
  limit has been reached" on the third message of the series" and "NOT SENT 2/2 ... (Message-ID was only
  generated, not in Sent)". Same in `JQ25-MAIL/REPORT.md:9`.
- Archive index `2026-12/threads.html`: msg00926 (0/2), msg00927 (1/2), msg00976 (Jan's reply), and no
  `[RFC PATCH 2/2] VT-d` entry.

Jan was in Cc of the series, so a mail that left our provider would have reached his inbox whatever the
list moderation did. It never left. The same provider limit already cost us the blkback cover letter on
11 Dec (msg00798: "Sorry, my mail provider held the cover letter back."). 2/2 was never re-sent: the held
item's plan to send it alone was not carried out, and ACTIONS.md has no later line for it.

## Point 3: whether / how Xen can take such contributions

Not a claim to verify; it is the project's decision. The facts behind it, at `8deb1ca947a0`:

- `docs/process/sending-patches.pandoc:209-210`: "The author must be a natural person (not a team or just
  a company) and the `Signed-off-by:` tag must include the real name of the author (no pseudonym)."
- `docs/process/sending-patches.pandoc:212-219`: "AI agents MUST NOT add `Signed-off-by:` tags. Only humans
  can legally certify the Developer Certificate of Origin (DCO). The human submitter is responsible for:
  Reviewing all AI-generated code ... Adding their own `Signed-off-by:` tag to certify the DCO ... Taking
  full responsibility for the contribution".
- `CONTRIBUTING:68-71`: "All patches to the Xen Project code base must include the line
  "Signed-off-by: your_name <your_email>" ... This is required".
- `AGENTS.md:30-37` (rule 2, added by `16f1eff127`, authored 4 Dec, committed 7 Dec): "The human is the author
  and the sender. ... A `Signed-off-by:` tag always names a natural person".
- The `Assisted-by:` tag was removed from both documents by `5a6de28c70` (9 Dec); `grep -c Assisted-by` is 0
  in both. So our mails need no such tag; the one-line disclosure in the text stays.
- Roger Pau Monné, 11 Dec, on our blkback RFC (msg00788): "Regardless, I don't think we can take a patch
  without a SoB." And (msg00800): "I'm not a lawyer, but I'm afraid I don't feel comfortable taking your
  patches under my name. If someone else thinks they can to that please go ahead."
- Existing route for scanner-found bugs: `fefe9682f9` "ioreq: avoid insufficiently set up servers" (Jan,
  10 Dec) is a maintainer-written fix carrying "Reported-by: Roger Pau Monné" and "OSS-Scanner-ID:". That
  is why the reply offers plain bug reports as an option.

Jan does not say the RFCs are unwelcome. He says the project hasn't decided whether it can take them. The
reply accepts that, asks which form he wants, and holds back our non-security Xen fixes until then.

## Our own claims, re-checked on current staging

### Patch 1: clear_fault_bits() stops after the first fault recording register

- `xen/drivers/passthrough/vtd/iommu.c:2418-2438` is unchanged from our base `fd1959f8f6f5`. No commit has
  touched `xen/drivers/passthrough/vtd/` since then. Lines 2426-2427:
  `unsigned int reg = cap_fault_reg_offset(iommu->cap);` and
  `unsigned int end = reg + cap_num_fault_regs(iommu->cap);`. Lines 2429-2432 loop
  `do { dmar_writel(iommu->reg, reg + 12, DMA_FRCD_F); reg += PRIMARY_FAULT_REG_LEN; } while ( reg < end );`.
- `xen/drivers/passthrough/vtd/iommu.h:74`: `cap_fault_reg_offset(c)` is `((((c) >> 24) & 0x3ff) * 16)`, a
  byte offset. `iommu.h:68`: `cap_num_fault_regs(c)` is `((((c) >> 40) & 0xff) + 1)`, a count (1 to 256).
  `iommu.c:1022`: `#define PRIMARY_FAULT_REG_LEN (16)`.
- So `end` adds a count to a byte offset, while `reg` advances 16 bytes per pass. With N registers the loop
  runs ceil(N / 16) times, which is exactly once for N <= 16. The commit message of 1/2 says this.
- `__do_iommu_page_fault()` indexes the same registers as `reg + fault_index * PRIMARY_FAULT_REG_LEN`
  (`iommu.c:1049-1050`, `1060-1061`, `1064-1065`, `1068-1069`). Patch 1 uses the same scaling:
  `end = reg + cap_num_fault_regs(iommu->cap) * PRIMARY_FAULT_REG_LEN`.
- Callers: `init_vtd_hw()` (`iommu.c:2467`, takes `bool resume`) calls it per DRHD at `iommu.c:2484`. The
  interrupt remapping enable path calls it at `intremap.c:789` ("Clear previous faults"). That matches "after
  the IOMMU is enabled or resumed" in the cover letter.
- The loop came in with `80589800ae62` "VT-d: clear_fault_bits() should clear all fault bits" (Jan Beulich,
  2021-06-24). Its hunk has the same `end = reg + cap_num_fault_regs(iommu->cap)` line. So 1/2's
  `Fixes: 80589800ae62` is right, and Jan wrote the code in question.
- `git apply --check` of 1/2 on `8deb1ca947a0`: OK (patch file sha256
  `de66823cb0287f601e6f231ce693623e2c85b9159f69aebbc1726704b867fbcc`).

### Patch 2: for_each_rmrr_device() reads devices[devices_cnt]

- `xen/drivers/passthrough/vtd/dmar.h:107-111` is unchanged:
  `for (idx = 0; (bdf = rmrr->scope.devices[idx]) && idx < rmrr->scope.devices_cnt; idx++)`. A walk that
  doesn't stop on a zero BDF reads `devices[devices_cnt]` before the bound check ends it.
- The arrays are allocated with exactly `devices_cnt` entries: `dmar.c:325` `xzalloc_array(u16, cnt)` with
  `dmar.c:331` `scope->devices_cnt = cnt` (ACPI scopes, filled at `dmar.c:435`), and `dmar.c:1008`
  `xmalloc_array(u16, dev_count)` with `dmar.c:1035` `rmrr->scope.devices_cnt = dev_count` (the `rmrr=`
  option, filled at `dmar.c:1016-1018`).
- Ten call sites use the macro: `dmar.c:1163` and `iommu.c:1708, 2331, 2387, 2592, 2831, 2875, 2897, 2920, 3190`.
- History (`git log -L` on the macro): `ccfe4e0845` (2007) checked the bound first. `f800030ddb`
  (2008-07-04, "Restructure VT-d device scope and PCI bridge handling") introduced the read-before-check
  order, still with a `devices[i]` typo. `7d621b2b12` (2008-07-22) changed `devices[i]` to `devices[idx]`,
  which gave today's one-past-the-end read. So 2/2's `Fixes: 7d621b2b1205` is defensible. `f800030ddb` is
  where the order came from; if 2/2 is ever sent, the judge may mention it below `---`. That alone doesn't
  justify a v2.
- `git apply --check` of 2/2 on `8deb1ca947a0`: OK (patch file sha256
  `361bea37e8483cbbcdb32d394ffa46f99b364826b9c749f6c3feb27bce5cad73`).

## Statements in reply/reply.txt and what backs each

| Statement in the reply | Backed by |
|---|---|
| The RFC tag doesn't mean a design question; I used it because I can't add a Signed-off-by | `/srv/lanes/AGENTS.md` section 7 ("an anonymous fix goes upstream as an `[RFC PATCH]` without `Signed-off-by:`"); notes of queue item `XKe2e2-xen-xen-vtd-fault-regs-rmrr` |
| None of these patches can be committed as they are | `CONTRIBUTING:68-71`; `sending-patches.pandoc:209-210` |
| I should have said what I was asking for | Point 1 scan |
| Patch 1 scales the loop end by the register size, so the loop from 80589800ae62 visits all cap_num_fault_regs() registers | `iommu.c:2426-2432`, `iommu.h:68`, `iommu.h:74`, `iommu.c:1022`, the `80589800ae62` hunk, patch 1/2 |
| 2/2 isn't in moderation, it never went out; the provider refused it with a sending limit error after the first two mails | `ACTIONS.md:420`, the held file, `JQ25-MAIL/REPORT.md:9`, archive index |
| These patches come from an automated audit of the Xen code that Qubes OS uses, in which an AI coding assistant finds the bugs and writes and tests the fixes | `/srv/lanes/rules/BRIEF.md` lines 3-4 (the audit's goal); the 0/2's own disclosure; kit notes |
| Until you've decided, I won't send the other non-security Xen fixes I have | A commitment. `LESSONS-FOR-XEN-KITS.md` lists the five non-security kits the mail judge must hold |

## v2

Not warranted. Jan commented on no line of either patch, both still apply to staging, and the code they
change hasn't moved. What remains is 2/2 itself. It is prepared unsent in `followup-2of2/`, to go out
only if Jan or another maintainer asks for it in this thread.
