# XV-024 summary: second review of Xen chunks X44-0225 to X44-0234

All ten chunks are dom0 toolstack code in libxl: the end of libxl_dom.c, libxl_dom_suspend.c, libxl_domain.c, libxl_event.c, libxl_exec.c, libxl_internal.c and libxl_internal.h. I checked all 17 leads from the Gemini 4 Neon reviewer lanes XF44-0225 to XF44-0234 against the r44 code, their callers, libvirt 10.5.0 with the Qubes patches, qubes-core-admin, dev-qubes (QubesOS/xen `119f9b8f47`), r43, upstream staging, the XSA history, and earlier tracker and lane records. XF44-0225, 0232, 0233 and 0234 noted no leads. VERIFY.md has the verdict lines first and the reasoning with file:line after them. I ran no tests and wrote no test code.

## Verdicts

| Verdict | Leads | Lead ids |
|---|---:|---|
| refuted | 2 | 0226-03, 0227-01 |
| code-note | 9 | 0226-01, 0226-05, 0227-02, 0228-01, 0229-03, 0229-04, 0230-02, 0230-03, 0231-02 |
| needs-lab | 4 | 0226-02, 0226-04, 0229-01, 0231-01 |
| confirmed-source | 0 | |
| duplicate | 2 | 0229-02 (of 0226-02), 0230-01 (of 0229-03) |
| total | 17 | |

**Why two were refuted.** Both are dom0 xenstore transactions that retry on EAGAIN without a limit. A guest can only keep one spinning if every attempt collides with one of its writes. C xenstored rate-limits an unprivileged domain's writes whenever any transaction is open, and stops reading a domain that is out of credit (tools/xenstored/domain.c:369-384, 526-533), so the loops end after a few rounds.

**What the code-notes are.**
- Most are defects in dom0 API paths that no Qubes component uses: libxl_ao_abort, event-reported asynchronous operations, multi-threaded libxl_event_wait, and `xl trigger s3resume`.
- X44-0226-01 reports success for a suspend the guest refused. Only that guest's own state is misreported, because Xen pauses every domain during host S3 anyway.
- X44-0227-02 is dom0 process handling around the stub domain's QMP proxy: a stale-pid SIGHUP, and a cleanup that is skipped when the guest's libxl path disappears first.
- X44-0231-02 is an uninitialised log buffer on the out-of-memory path.

## Needs-lab items and what they need

| Item | Who can trigger it under Qubes defaults | What a test must show |
|---|---|---|
| X44-0226-02 (with 0229-02) | any qube that publishes a suspend event channel, at host suspend | libvirtd stuck in evtchn_fd_callback past the 60 s timeout while the qube sends on the channel, with other libvirt and qubesd calls blocked |
| X44-0226-04 | any qube that publishes a suspend event channel, at each host suspend or guest-requested soft reset | one leaked fd and one bound dom0 event channel in libvirtd per cycle, and the soft-reset rate a qube can reach |
| X44-0229-01 | a qube rewriting its own control/shutdown during suspend, or a network backend domain rewriting a vif state node during another qube's attach | libvirtd stuck in watchfd_callback past the 60 s xswait timeout, with its memory growing |
| X44-0231-01 with V-024-01 | a qube whose Linux stub domain is compromised, at a PCI attach or removal or at its own soft reset | how long libvirtd holds the libxl lock per MiB of small QMP events, growing quadratically and past the 10 s QMP timeout |

All four are availability effects on the dom0 libvirt daemon, which holds one libxl context for every qube, and on qubesd, which waits on it. None shows access to another domain's memory. STATUS counts 5 needs-lab: the 4 leads plus variant V-024-01.

## Variants

VARIANTS.md lists 7 new locations, found with 15 `similar` runs and 30 queries: 1 needs-lab, 5 code-notes and 1 refuted.

- **V-024-01 (needs-lab).** The QMP read loop that keeps parsing while the socket is readable. It goes with X44-0231-01.
- **V-024-02 (code-note).** The save path releases the guest's suspend binding but not the stub domain's.
- **V-024-03 (code-note).** The qdisk and device-model kills by stale pid, not reached in Qubes.
- **V-024-04 and V-024-05 (code-notes).** Two more QMP senders without a timer, which only dom0 or a dom0 QEMU reach.
- **V-024-06 (refuted).** An unused timer registration function.
- **V-024-07 (code-note).** A transaction that reads and writes outside itself, on the QEMU-backend path, not reached in Qubes.

## Sample of clean rows

I drew 3 clean rows per lane with `shuf -n 3 --random-source=<(yes 024)`: 25 rows in all, since XF44-0225 has only 1 clean row and XF44-0234 has none. XF44-0234's four rows are all `unreachable`; they are save, restore and bootloader helpers that only dom0 reaches, and the reasons match the code. I agree with all 25 sampled rows (SPOTCHECK.tsv). Two side notes from the reviewers also hold, and both are dom0-only:
- spawn_middle_death decodes the raw waitpid status, so non-zero exits of the startup monitor are never logged.
- retrieve_domain_configuration_end returns 0 when the domain name is gone.

## Ledger checks

- `ledger_check.py` printed `OK` for all ten ledgers.
- LEDGER.times has one line per function in every lane.
  - XF44-0228, 0232 and 0233 wrote every row at its own time, over 6.9 to 7.8 minutes.
  - XF44-0227, 0229 and 0231 wrote rows in bursts (6 to 9 distinct times) spread over 8.6 to 11.7 minutes.
- I applied XV-017's reading that "a few minutes" means under 6 minutes. REDO.tsv names two lanes:
  - XF44-0230: 45 rows at 6 distinct times, all within 4 min 19 s.
  - XF44-0226: 29 rows within 4 min 44 s of a 19-minute session. Each row has its own time, and its sample and leads held up, so this one is borderline.
- XF44-0225 (2 rows) and XF44-0234 (4 rows) are too small for the time test.

## Corrections and observations for other records

- **ENTRY-XEN-20261217 INVENTORY.md:106-107 (round R25).** It lists the guest-written control/ and device/suspend/event-channel paths into libxl (libxl_domain.c:770-845, libxl_dom_suspend.c:232-375 and 48-60) as reviewed and clean. Those ranges hold X44-0226-01, the event-channel path of X44-0226-02, and the leak of X44-0226-04, so the entry needs updating.
- **Same defects in XV-023's group (still running).** X44-0213-01 (libxl_aoutils.c:75) is X44-0229-01 seen from the callback side, and X44-0223-01 (libxl_dm.c:2412) is X44-0227-02 seen from the spawn side. One lab item can serve X44-0229-01 and X44-0213-01.
- **XF44-0226 on X44-0226-01.** Its lead says host S3 goes ahead with an untrusted qube still executing. Xen's freeze_domains pauses every domain at S3 entry (xen/common/domain.c:2524-2537), so the effect is a wrong state record only.
- **XF44-0231 on X44-0231-01.** Its reach uses the PCI attach when sys-net or sys-usb starts. At that point the stub domain's QEMU has not yet handled guest input. The triggers a compromised stub domain can use are a later PCI attach or removal, or the guest's own soft reset, which makes libvirt send query-cpus-fast.
- **XF44-0226 and XF44-0229.** They filed X44-0226-02 and X44-0229-02 separately, but these are one defect: the unbounded evtchn loop and the re-arm in the suspend callback.

## Model record

| Step | Model (from my transcript) |
|---|---|
| Reading the reviewer lanes, verifying each lead, searching for duplicates and earlier reports | anthropic/claude-opus-5-5 |
| Variant search: xenidx runs (Qwen3-Embedding-0.6B index) and reading the hits | anthropic/claude-opus-5-5 |
| Clean-row sample, ledger checks, model check of the reviewer transcripts | anthropic/claude-opus-5-5 |
| Writing VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, NOTES.md and this summary | anthropic/claude-opus-5-5 |

All 218 assistant messages of this lane are claude-opus-5-5, so no refusal-fallback model answered any part of it. The finder lanes XF44-0225 to XF44-0234 ran entirely on gemini/gemini-4-neon (60 to 249 assistant messages each), so this review is from another model family for each of them.
