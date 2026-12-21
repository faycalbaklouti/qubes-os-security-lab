# XV-R06 summary

This is a second review of the eight leads that the second redo lane XF44-0117-R2 noted in chunk X44-0117 (r44, `xen/arch/x86/mm/hap/`: guest_walk*.c, hap.c, nested_ept.c). The reviewer lane ran on Gemini 4 Neon. This lane ran on Claude Opus 5.5 and did source review only, with no tests. XV-013 and XV-R02 verified the two earlier passes of this chunk, and VERIFY.md points to their verdicts where R2 repeats them.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| duplicate | 7 | X44-0117R2-01 (XV-R02:X44-0117R-01, needs-lab there), X44-0117R2-02 (XV-002:X44-0020-01, needs-lab there and reproduced in XL-003), X44-0117R2-03 (XV-013:X44-0117-01), X44-0117R2-05 (XV-013:X44-0124-01), X44-0117R2-06 (XV-013:X44-0117-02), X44-0117R2-07 (XV-R02:X44-0117R-02), X44-0117R2-08 (XV-013:X44-0117-03, XSA-27) |
| code-note | 1 | X44-0117R2-04 |
| needs-lab | 0 | |
| confirmed-source | 0 | |
| refuted | 0 | One added claim inside X44-0117R2-07 is refuted: a wrapped `begin_pfn + nr_frames` changes no p2m entry |

Variants: one new location, V-R06-01 (`xen/arch/x86/mm/guest_walk.c:548`, code-note). It is the lower-level lookup of the same accessed/dirty write as X44-0117R2-04.

What this means for the queue:
- **X44-0117R2-02** is one more sibling of X44-0020-01, the merged item that the wave triage rates `sec:mid` and that XL-003 reproduced. It needs no item of its own, and the triage's sibling list can add it.
- **X44-0117R2-01** is the hap.c view of X44-0059-01 and X44-0117R-01: a guest can probably stop Xen with the mm lock-order `BUG()` on Intel hosts that run populate-on-demand qubes. It is still needs-lab, and no lab lane has it yet: no XL lane and no triage file names it.
- **X44-0117R2-04 and V-R06-01** are the only new defect. Xen's software page walk writes the accessed and dirty bits into page-table pages that the guest's own device model typed read-only or ioreq-server, although Xen's other write paths honour both types. The write stays in the guest's own memory, so it is a code-note, and nothing was prepared for submission.

## Sample agreement

`awk -F'\t' '$7=="clean"' LEDGER.tsv | cut -f1 | shuf -n 3 --random-source=<(yes R06)` over the lane's 20 clean rows picked `hap_write_p2m_entry_post`, `hap_alloc_p2m_page` and `hap_alloc`. All three agree with the reviewer (3 of 3), so REDO.tsv has only its header.

The reason for `hap_write_p2m_entry_post` adds context. Its deferred NPT flush is why XSA-535 affects AMD from 4.22 on, and r44's patch queue lacks the XSA-535 fix that r43 carries (patches 0507-0509). The fix is in the callers, not in this function, and the tracker already records that r44 gap in `proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap`.

## Ledger checks

| Check | Result |
|---|---|
| `ledger_check.py X44-0117 LEDGER.tsv` | `OK X44-0117 rows=43` (exit 0), on the aws2 copy, whose md5 matches `R/XF44-0117-R2/LEDGER.tsv` on the lab host |
| `LEDGER.times` | 43 lines, one per function, from 10:17:55Z to 10:45:15Z, in a session whose assistant messages ran from 10:16:22Z to 10:59:25Z. The transcript shows a `log_row()` helper that was called once per row, each time in its own tool call together with the source read of the next function. Two lead rows were rewritten at 10:54:39Z after the reviewer's bug-class pass. So the ledger was not written in one go, and no extra sample was needed. |

## Model record

| Step | Model |
|---|---|
| Reviewer lane XF44-0117-R2, all steps | `ai-gateway/gemini/gemini-4-neon`: 122 of 122 assistant messages in its session file (`/root/.omo/agent/sessions/--srv-lanes-XF44-0117-R2--/2026-12-21T10-15-17-066Z_01a29819-2f4a-7aa6-b4b0-a7fb357f8309.jsonl`) |
| This lane: code reading, verdicts, variant search, spot checks, ledger checks, all files written | `anthropic/claude-opus-5-5` (thinking max): every assistant message of this lane's transcript (57 in the session file and 170 in `out.jsonl`, counted at 2026-12-21T11:48:30Z) |

The first attempt at this lane's turn was declined by the same model (a usage-policy refusal), and the refusal fallback ran it again on the same model. No Gemini model or other fallback answered any part of this lane. So the two lanes come from different model families (Google and Anthropic).

## Other notes

- No submission, queue item or public text was prepared, so the duplicate check for submissions and the style check don't apply. None of the functions behind these leads is named in the tracker's `docs/submissions.md`.
- R2's SUMMARY.md says populate-on-demand is on by default for HVM qubes without PCI devices. XV-R02 already corrected that: it applies to HVM qubes that announce Qubes services and to PVH qubes without memory hotplug.
- Not checked: any live behaviour. The test descriptions for the needs-lab items behind leads 01 and 02 are in XV-R02 (X44-0117R-01) and XV-002 (X44-0020-01), and XL-003 has the results for X44-0020-01.
- `skills loaded: qubes-code-quality (references/repos/xen.md) 2026-12-21T11:28:13Z`.
- Files in this lane dir: VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md, STATUS, and the index runs `xenidx-runs.sh` and `xenidx-runs.txt`.
