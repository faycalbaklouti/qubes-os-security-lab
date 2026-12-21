# XV-SW02 summary

All 35 leads now have a similar-code search on record. It found six new locations, none of which needs a lab test. Nothing was queued or posted.

## Counts

| Item | Count |
|---|---:|
| Leads searched | 35 |
| xenidx runs (one `similar` with -k 11 and two `query` with -k 10 per lead) | 105 |
| Hit entries read in the code (31 per lead, some functions repeat across runs) | 1,085 |
| New locations | 6 |
| code-note | 3 (V-SW02-01, V-SW02-04, V-SW02-05) |
| duplicate | 2 (V-SW02-03 of X43-0066-04, V-SW02-06 of X43-0082-06) |
| refuted | 1 (V-SW02-02) |
| needs-lab | 0 |
| confirmed-source | 0 |
| Spot checks and redo | none, this lane samples no ledgers |

The index alone doesn't cover patterns such as "every caller of this helper" or "every unchecked sscanf", so for every lead I also ran a grep or read a code path past the hits. SWEEP.tsv names it per lead, and HITS.md lists every hit with what its code shows. All six new locations came from those greps and code reads, not from the index hits themselves. All six sites are unchanged in r44 and in dev-qubes at 119f9b8f47.

## New locations

| Variant | Location | Verdict | What it is |
|---|---|---|---|
| V-SW02-01 | `xen/arch/x86/hvm/mtrr.c:586` | code-note | `hvm_set_mem_pinned_cacheattr()` bounds frame numbers with a byte-address width, the unit mistake of X43-0020-06; a stub domain reaches it, but the out-of-range entry has no effect |
| V-SW02-02 | `xen/arch/x86/mm.c:3113` | refuted | the second plain `type_info` update in `_get_page_type()`; no race under the Qubes configuration, but a fix of X44-0111-01 on that side should cover it |
| V-SW02-03 | `tools/libs/light/libxl_device.c:1706` | duplicate X43-0066-04 | xl devd raises `pvqemu_refcnt` before the QEMU spawn succeeds |
| V-SW02-04 | `tools/libs/light/libxl_pci.c:256` | code-note | unchecked `sscanf()` on a dom0-owned PCI backend node |
| V-SW02-05 | `tools/libs/light/libxl_aoutils.c:512` | code-note | the PV bootloader's openpty child is never initialised, so a pre-fork failure hangs domain creation |
| V-SW02-06 | `tools/vchan/vchan-socket-proxy.c:289` | duplicate X43-0082-06 | one more `exit(1)` on a per-connection vchan error in the dom0 proxy |

## Candidates that were already on record

These matched a lead's pattern but are leads or variants already, so they aren't in VARIANTS.md:

| Site | Found under | Existing record |
|---|---|---|
| `inject_event()` indexes `d->vcpu[]` with a stub-domain value (dm.c:306) | X43-0040-03 | lead X44-0138-04, XV-003 V-003-05, XV-012 V-012-11 |
| `pvpmu_init()` and `pvpmu_finish()` index `d->vcpu[]` (vpmu.c:570, 618) | X43-0040-03 | lead X44-0027-06 |
| altp2m notify operations index `d->vcpu[]` (hvm.c:4732, 4754) | X43-0040-03 | lead X43-0020-04 |
| create-domain returns with `domctl_lock` held (domctl.c:662-672, Qubes patch 1011) | X43-0041-01 | lead X43-0012-01 |
| `libxl__device_pci_from_xs_be()` unchecked `sscanf()` (libxl_pci.c:2515) | X43-0067-02 | lead X44-0241-08 |
| xHCI DbC capability walk and port reset (xhci-dbc.c:781-846) | X44-0301-02 | lead X44-0306-02 |
| EHCI debug registers on a single mapped page (ehci-dbgp.c:1325-1351) | X44-0301-02 | XF44-0301 FINDINGS.md:178 |
| xHCI DbC receive length checked only by `ASSERT()` (xhci-dbc.c:643) | X44-0301-03 | lead X44-0306-04 |
| `connect_vchan()` waits with no timeout; the proxy leaves `ctrl->blocking` unset | X43-0082-02 | leads X43-0082-08, X43-0082-04 |

## Other things seen

The earlier verifiers' folders explain part of the gap. For 19 of the 35 leads, the verifier's variants/ folder holds raw run output (those of XV-029, XV-030, XV-033, XV-034, and XV-035 except X43-0079-06), but its VARIANTS.md names none of these leads. For the other 16 (those of XV-031, XV-038, XV-039 and XV-PILOT-C, plus X43-0079-06) there is no raw output either.

While comparing the r44 hits of X44-0096-02 with r43, I saw that r44's `guest_remove_page()` lacks XSA-535 patch 1 and its `xenmem_add_to_physmap()` lacks XSA-537. Both gaps are already recorded: tracker proof QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap and XV-014 SUMMARY.md:36.

xenstored's `readfd()` turns `EAGAIN` into 0 and then treats 0 as end of connection (posix.c:209-222). It isn't this sweep's pattern, and I didn't judge its reach.

## Models

Models used: Claude Opus 5.5 (`claude-opus-5-5`, anthropic) for every step, and the local embedding model Qwen/Qwen3-Embedding-0.6B inside xenidx.py for the 105 searches.

The first did all of the work: reading the leads and verdicts, writing the queries, reading the hits, the extra greps, the duplicate searches, the verdicts and these notes. Every assistant message of this session's transcript names that model (164 at the count before writing these files), and no refusal fallback answered. family.note records that Fable was unavailable at start, so the writer gate chose its fallback writer.

## Style check

I ran `style-check --kind issue` on VARIANTS.md, VERIFY.md and SUMMARY.md, as for tracker notes. None has a FAIL. VARIANTS.md keeps 20 [high] warnings, all of them about parentheticals or identifier density. They come from the file and line references and function names a reader needs to find the code, so I kept them. SUMMARY.md keeps the models-line warning, because the brief asks for the model record here. These files aren't submitted text.

## Files

- SWEEP.tsv: one row per lead.
- VARIANTS.md: the six new entries.
- VERIFY.md: their verdict lines first.
- HITS.md: every hit, per lead.
- runs/: the 105 raw xenidx outputs, each with its command on the first line.
- SPOTCHECK.tsv and REDO.tsv: header only.
- NOTES.md and STATUS.

Written with AI assistance: Claude Opus 5.5 ran the searches, read every hit in the code and wrote these notes, and no person checked them by hand.
