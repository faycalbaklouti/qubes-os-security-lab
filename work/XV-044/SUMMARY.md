# XV-044 summary

Second review of the 12 leads from XF44-0334 to XF44-0343 (Xen 4.22 r44 chunks X44-0334 to X44-0343: x86 headers, `mpparse.c`, `numa.c`, `pv/dom0_build.c`, `setup.c`, `smpboot.c`, `spec_ctrl.c`). All ten finder lanes ran on Gemini 4 Neon. This lane ran on Claude Opus 5.5, a second model family. It is a source review only: no tests, no lab runs, no test code.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| needs-lab | 3 | X44-0343-01, X44-0343-02, X44-0343-03 |
| code-note | 6 | X44-0337-02, X44-0339-01, X44-0339-02, X44-0341-01, X44-0341-02, X44-0341-03 |
| duplicate | 3 | X44-0336-01 (XV-017:X44-0156-03 and V-017-01), X44-0337-01 (XV-001B:X44-0005-04), X44-0340-01 (upstream f93ffa1309) |
| confirmed-source | 0 | |
| refuted | 0 | |

New locations in VARIANTS.md: 2, both code-note. V-044-01: `socket_cpumask[]` and `tsc_adjust[]` are indexed by a hot-added CPU's package id with no check against `nr_sockets`. V-044-02: `efi_check_config()` inverts the MP table checksum test.

The three needs-lab leads are all in `spec_ctrl.c` and affect Qubes defaults on particular CPUs:

- **X44-0343-01:** CPU 0 keeps a copy of Xen's MSR_SPEC_CTRL value taken before BHI_DIS_S is added. On Intel hosts with BHI_CTRL (Alder Lake and later), Xen on CPU 0 then runs after every guest exit without the BHI mitigation. This has been in the code since XSA-456's own commit.
- **X44-0343-02:** The `spec-ctrl=unpriv-mmio` option that Qubes builds into Xen makes the TAA logic keep TSX enabled under `smt=off` (when SMT is on in firmware and the CPU enumerates FB_CLEAR). Qubes without passthrough then get no VERW scrubbing.
- **X44-0343-03:** Xen's GDS model list lacks Skylake client (0x4e, 0x5e), which Linux has treated as affected since c9f4c45c8ec3 and which never got GDS microcode. Xen therefore tells guests GDS_NO and never disables AVX.

All three are unchanged in staging (18 Dec) and dev-qubes, and present in r43. Each test needs specific bare-metal hardware; VERIFY.md says what it should observe.

## Ledgers and the spot check

`ledger_check.py` passes for all ten ledgers (`OK X44-03nn`, exit 0). All ten `LEDGER.times` files were written in one go:

| Lane | Rows | Time span of the rows |
|---|---:|---|
| XF44-0334 | 18 | 07:39:26Z, one second |
| XF44-0335 | 22 | 07:39:04Z, one second |
| XF44-0336 | 5 | 07:42:34Z, one second |
| XF44-0337 | 35 | 07:43:43Z to 07:45:21Z, 98 seconds in five batches |
| XF44-0338 | 7 | 07:43:24Z, one second |
| XF44-0339 | 29 | 07:49:33Z, one second |
| XF44-0340 | 5 | 07:44:43Z, one second |
| XF44-0341 | 30 | 07:54:08Z, one second |
| XF44-0342 | 15 | 07:41:24Z, one second |
| XF44-0343 | 9 | 07:54:24Z, one second |

So every lane was sampled six times where it had enough rows. Only XF44-0334 had six clean rows. XF44-0335, XF44-0336 and XF44-0337 have two each, and the other six lanes have none. For those lanes the sample was filled with `unreachable` rows drawn the same way, because that verdict is where a missed guest path would hide. The rows are marked as substitutes in SPOTCHECK.tsv. XF44-0336 has no `unreachable` rows and XF44-0340 only four, so they have 2 and 4 sampled rows.

The sample agreement is 54 of 54 rows: 12 clean rows and 42 substitutes. No sampled row misses a guest-supplied value, so REDO.tsv has only its header.

Two sampled rows carry defects outside the guest-reach question. XF44-0337's `efi_check_config` row notes the inverted checksum, which is now recorded as V-044-02. XF44-0341's `smp_store_cpu_info` row doesn't mention the unchecked socket index, now V-044-01. Both are boot-, dom0- or hardware-only.

## Notes for the orchestrator

- XF43-0112, the r43 lane for the same `spec_ctrl.c` span, raised the same three defects as X43-0112-01, -02 and -03. It did so about 30 minutes after XF44-0343, on the same model family. The r43 code is the same in substance (2280 against 2546, 2448 and 2511-2513, the same 11-model list), so those leads should get the same verdicts as X44-0343-01, -02 and -03.
- X44-0337-01 gives X44-0005-04 (XV-001B, needs-lab) its first cross-family check, and the check agrees.
- XV-002's reach note for X44-0018-01 says HVM and PVH guests get -ENOSYS for `domctl`. That is wrong: `hypercall-defs.c:278` has `do` in the hvm32 and hvm64 columns, so ordinary qubes reach the pre-XSM domctl sub-ops as well.
- X44-0340-01 is fixed upstream by f93ffa1309 (in dev-qubes, not in stable-4.22). Its trigger, memory hot-add above 5 TiB, doesn't exist on Qubes hardware.
- Nothing was queued and no submitted text, patch or proof page was prepared, so `style-check` doesn't apply.

## Model record (from this lane's transcript)

Transcript: `/root/.omo/agent/sessions/--srv-lanes-XV-044--/2026-12-21T07-58-09-967Z_01a2979b-a62f-7bb0-89a6-c131052b80ba.jsonl`. It has 68 assistant messages, all `anthropic/claude-opus-5-5`, with no refusal fallback.

| Step | Model |
|---|---|
| Lead verification (code, callers, XSM, config, r43, dev-qubes, staging, XSA list, earlier records) | anthropic/claude-opus-5-5 |
| Variant search (xenidx and greps) and the two new locations | anthropic/claude-opus-5-5 |
| Spot check, ledger gate, LEDGER.times check | anthropic/claude-opus-5-5 |
| VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md, NOTES.md, STATUS | anthropic/claude-opus-5-5 |
| Finder lanes XF44-0334 to XF44-0343 (for reference, from their SUMMARY.md files) | ai-gateway/gemini/gemini-4-neon |

## Files

VERIFY.md (verdict lines first), VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, NOTES.md (skills, hosts and method), `xenidx-runs.txt` (the 36 index runs) and STATUS.
