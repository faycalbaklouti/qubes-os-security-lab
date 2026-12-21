# XV-007B summary

Second-family code review of the 38 leads that reviewer lanes XF44-0058 to XF44-0067 noted in Xen chunks X44-0058 to X44-0067 (vmx.c, vvmx.c, vpic.c, vpt.c, i387.c, guest_pt.h and the HVM headers). Every lead was checked again from the r44 code, with r43 and dev-qubes 119f9b8f47 for comparison, and with the tracker and earlier verifier lanes for earlier reports. Source review only: no tests and no test code. XV-007's lane dir was not opened. One sentence in XV-008's VERIFY.md quotes XV-007's verdict on X44-0060-02; I read it after reaching my own verdict on that lead.

## Verdicts

| Verdict | Leads | Count |
|---|---|---:|
| needs-lab | X44-0059-01, X44-0064-01, X44-0064-02, X44-0064-05 | 4 |
| confirmed-source | none | 0 |
| code-note | X44-0058-01, X44-0058-02, X44-0060-02, X44-0061-02, X44-0062-01 to X44-0062-07, X44-0063-03 to X44-0063-11, X44-0063-13, X44-0064-03, X44-0064-07, X44-0065-01, X44-0067-01, X44-0067-02 | 26 |
| duplicate | X44-0060-01 and X44-0061-01 (of X44-0035-01), X44-0063-01 (of X44-0062-05), X44-0063-02 (of X44-0062-02), X44-0064-04 (of X44-0050-02), X44-0064-06 (of X44-0034-02), X44-0066-01 (of X44-0020-01) | 7 |
| refuted | X44-0063-12 | 1 |

The four needs-lab items, in plain terms:

| Lead | What a guest-side value can reach | Reach |
|---|---|---|
| X44-0059-01 | The CR3 page pre-fetched by hap_update_paging_modes() (64-bit GFN) differs from the one vmx_load_pdptrs() looks up (32-bit), so a populate-on-demand fill can run under the paging lock and stop Xen at the mm lock-order BUG() | HVM or PVH qube on Intel that uses populate-on-demand; also reported from hap.c as X44-0117R-01 |
| X44-0064-01 | The vPIC poll read clears a bitfield without irq_lock, which can undo another vCPU's special-mask-mode write and leave int_output set with no deliverable IRQ: release-build BUG_ON in vpic_intack() | HVM qube with 2 or more vCPUs |
| X44-0064-02 | The S3 reset rewrites the vPIC without irq_lock: a stale int_output reaches the same BUG_ON, or a master PIC seen with is_master 0 writes into the d->arch.hvm.irq pointer (objdump of the 4.22 release build shows the two-store window) | Device-model stub domain of an HVM qube, with interrupts asserted from other pCPUs |
| X44-0064-05 | pt_resume() can re-link a platform timer while create_periodic_time() links it again, leaving a self-linked tm_list entry, and pt_update_irq() then loops forever with tm_lock held | HVM qube with the emulated PIT, vRTC or vHPET and several vCPUs |

Two verdicts differ from earlier verifiers. X44-0064-02 is the same spot as XV-006's V-006-01, which XV-006 rated code-note; that rating misses the release-build BUG_ON and the is_master window, so I rate it needs-lab. X44-0066-01 duplicates X44-0020-01, which XV-002 rated needs-lab; XV-002's note says Gemini fallbacks completed that lead, so this is the first Claude-family reading of it, and I agree with needs-lab. For the other duplicates my reading agrees with the earlier verdict (X44-0035-01 needs-lab, X44-0050-02 needs-lab, X44-0034-02 code-note).

All 18 vvmx.c leads depend on nested HVM, which Qubes disables for every qube (qubes-core-admin templates/libvirt/xen.xml:23-34) and upstream lists as Experimental. Several of them would stop Xen if nested HVM were enabled (X44-0062-06, X44-0062-07, X44-0063-03), so they stay code-notes only because of that setting.

Code-notes with an effect beyond the guest under a non-default setting, worth a plain Xen bug note rather than a lab test under Qubes defaults:
- X44-0061-02: with vpid=0 (or Xen nested under a hypervisor without VPID), vmx_vmenter_helper() never issues the deferred INVEPT, so stale EPT translations to freed frames can survive. No earlier report found.
- X44-0058-01 and X44-0058-02: per-CPU posted-interrupt blocking list corruption, only with iommu=intpost.
- X44-0067-02: NULL hook call on AMD with iommu=intpost when an MSI is bound for a passed-through device.
- X44-0060-02: INVVPID with VPID 0 and BUG() with asid=0 or unrestricted_guest=0.

## Similar code

111 xenidx.py runs (one similar and two queries for each of the 37 leads not refuted), plus two whole-file checks of hvm.h. Three locations: V-007B-01 and V-007B-02 (code-note, the VMCS switch windows in vmcs.c that X44-0063-06 also has, needing nested HVM and vPMU), and V-007B-03 (refuted: xrstor()'s fault retry initialises the x87 state, so the FXRSTOR leak of X44-0065-01 has no XSAVE counterpart). No new needs-lab item.

## Spot checks and ledgers

- ledger_check.py: OK for all ten ledgers (`OK X44-00nn rows=N`).
- Clean-row sample: 45 rows, chosen with `shuf -n 3 --random-source=<(yes 007B)` on the rows with verdict clean, in file order. Extra rows for ledgers written in one go came from `shuf -n 6` with the same seed, taking the first rows not already sampled.
- One-go rule I used: LEDGER.times spans 5 minutes or less, or has fewer distinct times than one per four rows. That flags XF44-0058 (8 distinct times for 47 rows), XF44-0061 (2 min 56 s), XF44-0062 (9 for 71), XF44-0063 (4 min 54 s), XF44-0066 (6 for 43) and XF44-0067 (6 for 76); those lanes got 6 sampled rows, except XF44-0061 (4 clean rows) and XF44-0062 (5 clean rows), where all clean rows were sampled.
- Agreement: 45 of 45 sampled rows are clean in my reading too (100%). In four rows the function reaches a defect that is already a lead of the same lane (noted in SPOTCHECK.tsv). REDO.tsv has only its header.

## Model record

| Step | Model |
|---|---|
| Lead verification, earlier-report search, verdicts | anthropic/claude-opus-5-5 |
| Similar-code search and review | anthropic/claude-opus-5-5; xenidx.py ranks hits with its embedding model Qwen/Qwen3-Embedding-0.6B |
| Clean-row re-review, ledger checks | anthropic/claude-opus-5-5 |
| VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md | anthropic/claude-opus-5-5 |

From this lane's out.jsonl, all 156 assistant messages are claude-opus-5-5 (Fable was unavailable at start, so the writer gate picked Opus 5.5). Several attempts were stopped by the provider and re-run on the same model; no Gemini or GPT model answered any part. The reviewer lanes' transcripts name gemini/gemini-4-neon (XF44-0066 also gemini-4-carbon), so this is a second-family check.

## Hosts and files

Code reading, xenidx.py and ledger_check.py ran on aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636). The reviewer lane dirs, dev-qubes, the tracker and the earlier lane records were read on the lab host (boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88), and nothing was written there except this lane dir. Files: VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md, STATUS, NOTES.md, variant-jobs.json, variants-raw.txt. Nothing was queued, posted or mailed, and no proof folder was prepared.
