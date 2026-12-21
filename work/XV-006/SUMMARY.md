# XV-006: second review of XF44-0048 to XF44-0057

This lane is the second, other-family review of the 20 leads that ten Gemini 4 Neon reviewer lanes noted in the r44 chunks X44-0048 to X44-0057 (Xen 4.22.0 with the qubes-vmm-xen `main` queue). The code is nested and plain SVM, the VMCB, the vIOAPIC, Viridian time and MSRs, the vLAPIC, VMX entry, interrupt assist and real mode, and the VMCS. Every lead has a verdict in `VERIFY.md`, reasoned from the code with file:line references, and nothing was tested.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| needs-lab | 3 | X44-0050-02, X44-0050-03, X44-0055-01 |
| confirmed-source | 1 | X44-0053-01 |
| code-note | 9 | X44-0048-01, X44-0048-02, X44-0049-02, X44-0050-04, X44-0052-01, X44-0053-02, X44-0056-01, X44-0056-02, X44-0057-01 |
| duplicate | 4 | X44-0050-01, X44-0050-05, X44-0051-01, X44-0051-02 |
| refuted | 3 | X44-0049-01, X44-0054-01, X44-0056-03 |

`VARIANTS.md` adds 4 locations found with `xenidx.py` (51 runs, a `similar` and two `query` runs for each of the 17 leads that weren't refuted, in `XENIDX-RUNS.txt`). V-006-01, V-006-02 and V-006-03 are code-notes, and V-006-04 is refuted.

## For the lab queue

These are the three needs-lab leads, most promising first. The "What a test should show" paragraph of each lead in `VERIFY.md` says what a test should observe. No test code was written.

1. **X44-0050-02: lock-order deadlock between `irq_lock` and the vRTC and vHPET locks.** The kernel of any HVM qube can reach it with no help from another domain: sys-net and sys-usb by default, with 2 vCPUs. One vCPU keeps moving the i8259 target through RTE 0 of the vIOAPIC while the other keeps writing RTC register B. Both loops are plain emulated accesses, so the race window comes round on every iteration. If it hits, two pCPUs spin in Xen for good and `xl destroy` of the qube can't finish. Xen would treat that as a guest-triggered host denial of service.
2. **X44-0055-01: host crash from a stub domain on Intel.** A failed VM entry jumps back with `%rbx` cleared, and that is fatal when the domain is already shutting down while the vCPU is deferring the shutdown. Every step is in the code, and the only timing condition is that no schedule softirq is pending at one point. The trigger is the unvalidated `XEN_DMOP_inject_event`, which the tracker keeps as EXP-U19-05, `[bug:low]` and tracker-only, on the grounds that release builds only crash the target guest. If the test confirms the chain, that rating needs re-judging.
3. **X44-0050-03: S3 reset race.** The S3 reset clears `vioapic->domain` without `irq_lock`. The stub domain can reach it, and so can the guest itself by entering S3, because an unmodified QEMU sets the S-state parameter. The window is short and deliveries are rare while the domain is paused, so a debug build with a delay inserted in the reset is the practical way to show it.

X44-0053-01 is confirmed from the source. One sub-dword string write to the ICR makes Xen print a `WARN()` with a full register dump, and a guest in a loop can do it without any rate limit. That floods Xen's console ring, but it is not a security issue under the Qubes threat model, so it is a tracker note at most (non-security submissions stopped on 14 Dec).

## Duplicates

- X44-0050-01: duplicate of XSA-549 (fixed upstream on 11 Dec), tracker `advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md` with patch `0012`.
- X44-0050-05: duplicate of EXP-U19-04, tracker `work/EXP-U19-ver/SUMMARY.md` and `proofs/xenproject__xen__hvm-s3-vioapic-dmop-hardening`.
- X44-0051-01: duplicate of EXP-U4-02, tracker `proofs/xenproject__xen__viridian-stimer-overflow`, sent as an RFC to xen-devel with Cc security@xenproject.org on 12 Dec.
- X44-0051-02: duplicate of XEN-KITS-stime2tsc, tracker `proofs/xenproject__xen__stime2tsc-overflow`, reported to security@xenproject.org on 16 Dec.

## Sample of clean rows

I sampled 24 rows, 3 from each of the eight reviewers that have clean rows. They were picked with `shuf -n 3 --random-source=<(yes 006)` over each ledger's clean rows in file order, and the pick was reproduced at 03:09 UTC. XF44-0048 has no clean rows (its single row is a lead), and neither does XF44-0054 (12 unreachable rows and 1 lead).

My verdict matched the reviewer's on 23 of the 24 rows. The one disagreement is XF44-0053's `vlapic_adjust_i8259_target`, marked clean. Its vIOAPIC caller holds `irq_lock` while it takes the timer locks, which is half of the deadlock in X44-0050-02, so the row goes to `REDO.tsv`.

## Ledger checks

`ledger_check.py` passes for all ten ledgers: on the lab host at 02:12 UTC, on aws2 during attempt 1, and on aws2 again at 03:09 UTC. The files were unchanged throughout (md5 checked).

Every LEDGER.times file has exactly one line per ledger row, in time order. Its first line comes 3.8 to 19.1 minutes after the lane started and its last 5.5 to 11.4 minutes before the lane ended (`LEDGER-TIMES.txt`), so none was written in one go. Some wrote rows in batches:

- XF44-0049 wrote 53 of its 67 rows within 82 seconds, but all 53 are one-line `VMCB_ACCESSORS` getters and setters.
- XF44-0050 and XF44-0051 wrote rows in batches of up to 7 and 8 per source section, spread over about 10 minutes.
- XF44-0055's 11 rows span 5 minutes but follow the file order one by one, and its three sampled rows agreed.

None of these meets the redo criterion.

## Redo

`REDO.tsv` has one row: XF44-0053, `vlapic_adjust_i8259_target`, for the missing lock context.

## Calibration of the reviewers

Every issue confirmed here came from the reviewers' own leads, the deadlock and the VMX chain included, and the sample found one clean row that missed its caller's lock context. The reviewers overstated four leads:

| Lead | Reviewer's claim | What the code shows |
|---|---|---|
| X44-0049-01 | Host-wide TLB effect | The instructions raise #UD in a guest |
| X44-0054-01 | Use-after-free | Not reachable once the domain is paused |
| X44-0056-03 | Wrong MSR match | No caller can produce one |
| X44-0052-01 | Reaches every default HVM qube | Viridian is off by default in Qubes |

## Models used

| Step | Model |
|---|---|
| Reviewer lanes XF44-0048 to XF44-0057 (the input) | Gemini 4 Neon (`ai-gateway` `gemini/gemini-4-neon`). Every assistant message in each transcript (48 to 92 per lane) came from it. |
| Second review, attempt 1 (21 Dec, 01:23-02:36 UTC): verdicts, variants, index runs, sample, ledger gate | Claude Opus 5.5: `anthropic/claude-opus-5-5` (79 assistant messages) and `ai-gateway-anthropic/claude-opus-5-5` (9). It stopped after 20 provider errors in a row, before STATUS. |
| Second review, attempt 2 (from 02:42 UTC): re-reading the code behind all needs-lab, confirmed-source and refuted verdicts and the variants, two reach corrections, LEDGER.times check, gate re-run, SUMMARY | Claude Opus 5.5: `anthropic/claude-opus-5-5`, then `ai-gateway-anthropic/claude-opus-5-5` after a route change by the retry engine |

No Gemini, GPT or other model family answered any part of XV-006, and no refusal fallback answered.

## Limits

- Every verdict comes from reading the source. No test, test code or lab VM was used.
- X44-0049-01 relies on the AMD APM for the hardware behaviour (INVLPGB and TLBSYNC raise #UD in a guest while the enable bit at VMCB offset 0x090 is clear), not on Xen code.
- The dev-qubes clone (`119f9b8f47`, 22 Nov) has no upstream `staging`, so fixes after 22 Nov were checked against the tracker and the public XSA list only. XSA-549 is the only one that applies here.
- Viridian being off by default in Qubes comes from reading libvirt's libxl driver, not from a running system.
- Nothing was queued, posted or prepared for publishing, and there is no proof-for-publish folder. No VM, build, job or monitor was started, so there is nothing to clean up.

Hosts: aws2 `qubes-lab-aws2` (boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`) for reading and index runs, and the lab host `<cloud-host>` (boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`) for the reviewer files, the dev-qubes clone and the tracker.
