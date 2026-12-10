# Sign-off — multi-step chain suites (lanes 19–27), focused re-check of edited lines

## Verdict: **`PASS`**

All five required changes from my chains review are applied in every place I named. The top-level documents now describe the chain results at the tier that was actually tested. Four small leftovers remain in lower-level files. None changes a result or overstates a claim in a document a reader starts from, so they do not block. They are listed in section 3.

**What this `PASS` means:** the documents match what the suites and the source show. It is not a statement that the audited software is free of exploit chains. No live Qubes test was run for this suite or for this review.

- **Date:** 2026-12-10 UTC
- **Target (read-only):** `/srv/qubes-lab/runs/pc-chains-20261210/tracker-wt` on the AWS verification host.
- **Scope:** the lines edited since my chains review, plus the regenerated logs, Trace 47 and the checksum file. This was not a new full audit.
- **Read-only check:** a hash of `git status --porcelain` and a SHA-256 over the suite, ledger, `traces/`, the three top-level documents and `.gitignore` matched before and after my runs.

---

## 1. Required changes

| Item | Status | What I checked |
|---|---|---|
| **C1** QubesDB leak source | **Fixed** | Root README, ledger row `C5` and advisory 18 now say the live traces used the one-shot helper, that `qubesd` is the normal writer, and that its leaked addresses were not captured or tested. Proof 23 opens section 2.1 with the same scope note and says the oracle-assisted result carries the conclusion. |
| **C2** Graph solver scope | **Fixed** | Proof 27 has a "single-label limit" note: labels are hand-assigned, one is tracked at a time, and the check cannot combine two weak results in one domain. The ledger, suite README, `traces/README.md` and the Trace 47 banner call it a consistency check. "Exhaustive" is gone. |
| **C3** Kernel slab census | **Fixed** | Root README, ledger row `C2` and the `01-HIGH` chain bullet all say the main kernel image was not scanned and that a plain integer counter at that offset would change the result. |
| **C4** "Each fix blocks independently" | **Fixed** | Stubdomain chain: the Xen patch is named as what closes it; the QEMU fixes "remove the modeled first-stage device bugs". Windows tools chain: "user-level launch remains until" the first-stage filter is also applied. Checked in the README, ledger, `00a` and advisory 40. |
| **C5** Hypervisor page reuse | **Fixed** | The `00a` verdict line, ledger Class D row, `advisories/README.md` and suite README item 1 now use the same sentence: modelled as reaching a Xen timer callback before the fix; not tested on a live hypervisor. |

My four section-4 commands print nothing on this tree.

## 2. Other checks

| Check | Result |
|---|---|
| `SHA256SUMS.txt` | 107 of 107 entries `OK`. |
| Lanes 23, 24 and 27 re-run in `--require-lab` mode | Calibration 4 of 4, then 3 of 3 pass (58.92 s). Lanes 24 and 27 had edited test files. |
| My three lane logs against the published logs | 0 differing lines after normalising addresses, temp paths and timings. |
| Unknown-state handling, all 31 logs | No line pairs `pc_unknown=1` with `PC_CONTROLLED=0`. |
| Trace 47 (re-recorded) | `.cast` text equals `.txt`. The banner and calibration lines now appear before the lane output. Nine lanes in order, all pass, 352.78 s. No document cites the old total. |
| `run_all_pc_proofs.py` diff | Only `flush=True` on the banner lines and an updated docstring. |
| `.gitignore` | The suite's logs are no longer ignored: 24 tracked, 9 new and visible to `git`, 0 ignored. |
| Verdict summary fields (my note N3) | Lanes 18, 24 and 26 now carry `1` before the fix, matching their labels. Lane 19 says `not_demonstrated` for the untested live case. |
| Suite README list (N4) and `WORKAROUNDS.md` section 18.9 (N5) | The list now numbers all five paths. Section 18.9 mentions the chain suites and Trace 47. |
| Secrets | No lab address, key file name, token or private-key material in the suite, ledger, logs, Traces 46–47 or the top-level documents. |

## 3. Leftovers (optional, no re-review needed)

1. **Proof 27.** Line 3 reads "an systematic" (typo). The title still says "All-Pairs … Reachability Proof", and the verdict file says the solver "proves all-pairs" reachability. Both are scoped by the note on line 15, but "consistency check" would match the other documents.
2. **Proof 23 line 16.** The summary table still says "Broken by two independent barriers" and lists per-process address randomisation first. The scope note ten lines below corrects it. One clause in the table would remove the mismatch.
3. **Solver label.** `INFO_LEAK_ONE_SHOT_STACK` was neither renamed nor annotated. Cosmetic, since the proofs now state the scope.
4. **Wording outside the nine audited advisories.** The phrase I flagged in `03-HIGH` and `21-MEDIUM` ("structurally" at 0, "cannot corrupt native CPU registers") is fixed there. The same boilerplate remains in 14 other advisories that I was not asked to audit. The chain bullets in `03-HIGH` and `21-MEDIUM` also still credit the image library first; the root README now leads with the forced `.png` suffix.

To find items 1, 2 and 4:

```bash
grep -n "an systematic\|All-Pairs" verification/pc-control-proofs/proofs/lane-27-chain-graph-reachability-solver.md
grep -n "two independent barriers" verification/pc-control-proofs/proofs/lane-23-chain-qrexec-qubesdb-gui-userspace.md
grep -lE "structurally .PC_CONTROLLED|cannot corrupt native CPU registers" advisories/*/*.md
```

## 4. Limits of this sign-off

- Lanes 19–22, 25 and 26 were not re-run in this pass. Lanes 19, 20 and 21 passed in my previous pass and their test files have not changed since.
- The 32-bit path of the guard remains unverified on this host.
- The main kernel image was not available with debug data, so the slab census limit in C3 stands as a stated gap, not a closed one.
- Whether `qubesd` addresses leak in practice was read from source, not captured live.

## 5. Cleanup

Scratch files were under `/tmp/pc_rev_fable6_work` on the AWS host and have been removed. The suite cleaned its own temp directories. No file under `tracker-wt` was modified. This file is outside `tracker-wt`.
