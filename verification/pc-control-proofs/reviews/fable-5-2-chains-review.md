# Review — multi-step chain suites (lanes 19–27) and updated `PC` documentation

## Verdict: **`NEEDS-CHANGES`** (wording and scope only; no test result is wrong)

The new suites run cleanly and the published logs reproduce exactly. Five statements in the documents say more than the suites show. All five are text edits; none needs new code or a new run. They are listed in section 2, with a self-check in section 4.

- **Date:** 2026-12-10 UTC
- **Target (read-only):** `/srv/qubes-lab/runs/pc-chains-20261210/tracker-wt` on the AWS verification host.
- **What this review is:** re-runs of standalone models and static checks on the build host, source reading in the lab mirror, and document reading. I ran no live Qubes test and did not contact `dom0`. Package freshness was not checked.
- **Read-only check:** a hash of `git status --porcelain` and a SHA-256 over every file in the suite, the ledger, `traces/` and the three top-level documents matched before and after my runs.

---

## 1. What I checked and found correct

| Check | Result |
|---|---|
| `SHA256SUMS.txt` | 105 of 105 entries `OK` (33 logs, 31 proofs, 31 verdicts, 10 reviews). |
| Lanes 19, 20, 21, 23, 24, 27 in `--require-lab` mode | Calibration 4 of 4, then 6 of 6 lanes pass (109.51 s). |
| My six lane logs against the published logs | 0 differing lines in all six, after normalising addresses, temp paths and timings. |
| Unknown-state handling in logs 18–27 | 20 lines print `PC_CONTROLLED=UNKNOWN`. No line pairs `pc_unknown=1` with `PC_CONTROLLED=0`. |
| `PC_CONTROLLED=1` lines in lanes 20, 23, 25 | All are labelled calibration or contrast cases, not findings. |
| Trace 46 and Trace 47 | Each `.cast` carries the same text as its `.txt` and has uneven, real-looking gaps. Totals (620.44 s, 514.59 s, 320.70 s) match the run summaries and `traces/README.md`. |
| Counts across documents | "31 lanes", "73 advisories", "69 of 73" and "11 cases" agree in every audited file. No leftover "21 lanes", "67 advisories" or old Trace 45 links. |
| Round-4 self-check commands | All three print nothing on this tree. |
| Absolute wording in the new proofs and verdicts | No "impossible", "guarantee", "proven absent" or similar in lanes 18–27. |
| Secrets | No lab address, key file name, token or private-key material in the suite, ledger, logs or Traces 46–47. |
| Evidence-tier statements | Every new proof opens with what was tested and what was not. The root README says no live exploit was run. |
| Restore plus icon chain | The proof correctly names the forced `.png` file suffix as the first barrier. The source in the lab mirror confirms it. |

One extra probe supports a claim in the suite. I sourced a file that starts with a PNG signature in `bash` 5.2. Bash stopped at the first NUL byte, which in a PNG is byte 8. A planted command later in the file did not run.

---

## 2. Required changes

### C1. The QubesDB leak is not limited to a short-lived helper process

**Claim:** root `README.md` line 101, ledger row `C5`, advisory `18-MEDIUM` and Proof 23 section 2.1 say the leaked bytes come from a one-shot `qubesdb-write` process. They present per-process address randomisation as the first barrier.

**What the source shows:** before the fix, the client library function `qdb_write()` builds its header on the caller's stack without clearing it. The daemon then forwards that header to the guest unchanged. In normal operation the caller is `qubesd`, through the Python binding. `qubesd` is a long-running `dom0` daemon and writes to QubesDB at qube start and on network or firewall changes. The lab mirror of `qubes-core-admin` has write calls in six non-test modules.

**Why it matters:** the one-shot helper is what the live trace used. It is not the usual writer. Advisory 18 already notes that no `qubesd` capture was recorded. The lane-23 model also does not treat `qubesd` as a target.

**What still holds:** the second barrier. With exact addresses supplied, the tested daemons show no control. That result carries the conclusion.

**Fix:** say that the live capture used a one-shot helper, that `qubesd` is the normal writer per source, and that leaked `qubesd` addresses were not captured or tested. Drop "separate ASLR" as a general barrier. Rename the solver primitive `INFO_LEAK_ONE_SHOT_STACK` or add a note next to it.

### C2. The graph solver cannot find chains nobody encoded

**Claim:** Proof 27 line 3 calls the search "exhaustive". The ledger calls it "all-pairs primitive composition". Both report five pre-fix chains and no others.

**What the code does:** each advisory is given one hand-written label. The search carries one label at a time. Only execution-type labels and three specially tagged labels can feed a next step. Labels such as "information leak", "bounded counter write" and "crash" are never accepted as input to any edge. The test then asserts the five expected chains by name.

**Why it matters:** the solver confirms that the per-advisory classifications are consistent with each other. It cannot combine two weak results in one domain, such as a leak plus a bounded write, into a stronger one. That is the usual shape of a real exploit chain. Those combinations are examined by hand in lanes 20 and 23, not by the solver. The post-fix "0" is also true by construction, because every edge is switched off when its patches are marked applied.

**Fix:** in Proof 27, ledger row `Graph` and the `traces/README.md` rows, describe it as a consistency check over hand-assigned labels. State the one-label limit. Replace "exhaustive".

### C3. The kernel slab census covers 12 modules, not the kernel

**Claim:** root `README.md` and ledger row `C2` report that 0 of 44 structures place a function pointer or reference counter at the affected offsets, under the heading "barriers".

**What the suite shows:** the census reads debug data from 12 modules and one object file. Proof 20 line 80 says it does not cover the main kernel image. The lane's own contrast case shows that a plain integer counter at that offset does lead to control in the model. No main kernel image with debug data exists in the lab, so I could not extend the census.

**Fix:** carry the Proof 20 caveat into the README bullet, ledger row `C2` and the `01-HIGH` chain bullet. One sentence is enough: the main kernel image was not scanned, and an object with a plain counter at that offset would change the result.

### C4. "Each fix blocks the chain independently" needs two qualifiers

- **Stubdomain chain (README row 1, ledger `C1`, advisory `00a`):** the QEMU fixes remove only the first-stage bugs that were modelled. The first stage was never shown live; `00a` itself says so. Any other way into the stubdomain restores the chain. Only the Xen patch closes it. Say that.
- **Windows tools chain (README row 3, ledger `C6`, advisory 40):** with only the pipe fix applied, the suite still records 9 of 9 cross-qube program launches at user level. Proof 24 line 38 says this. The summaries do not. Add "user-level launch remains until the first-stage filter is applied".

### C5. The hypervisor-reuse result is described two ways

Lane 19 now models reuse of the freed page by Xen's own heap and reports that the model reaches a Xen timer callback before the fix. The root README and ledger section 2b say this. These four places still say only "not tested":

- the `00a` verdict line,
- the ledger Class D row,
- `advisories/README.md` line 14,
- item 1 of the suite README.

**Fix:** use one sentence everywhere: modelled in lane 19 as reaching a Xen timer callback before the fix; not tested on a live hypervisor.

---

## 3. Non-blocking notes

- **N1. Absolute wording in two advisories.** `03-HIGH` and `21-MEDIUM` say these bugs "cannot corrupt native CPU registers" and are "structurally" at 0. Earlier rounds replaced this phrasing elsewhere. Suggested: "not observed; these are Python logic bugs with no native memory write on the tested paths".
- **N2. Lead with the stronger barrier.** The README and the `03-HIGH` and `21-MEDIUM` chain bullets credit the image library for stopping the restore plus icon chain. The stronger reason is that the destination name always ends in `.png`. The test docstring says PNG data is "never valid shell"; "not executed by the tested shell" is safer.
- **N3. Summary fields in verdict files.** Lanes 18, 24 and 26 carry `pc_controlled_pre_fix: 0` next to a verdict label that says Class D before the fix. Lane 21 uses `1`. Each file has a separate field with the right value, so nothing is hidden, but a reader of the one field is misled. Lane 19 has `pc_controlled_pre_fix_unassisted_live: 0` for something that was never run; "not demonstrated" would be accurate.
- **N4. Suite README list.** The summary says five paths and then numbers three. Add the Windows grant-revoke path and the build-host path to the list, or point to the root README table.
- **N5. `WORKAROUNDS.md` section 18.9** does not mention the chain suites or Trace 47.
- **N6. Readability.** The new root README table is a clear improvement. The three "why other chains failed" bullets under it are still long. A reader without the lane names in mind will struggle with the third one.
- **N7. Not verified here.** Lanes 22, 25 and 26 were read but not re-run. The 32-bit path of the guard is still unverified on this host.

---

## 4. Self-check after the edits

Run from the repository root. Each command should print nothing.

```bash
grep -n "one-shot .execve" README.md verification/pc-control-proofs/README.md
grep -n "exhaustive" verification/pc-control-proofs/proofs/lane-27-chain-graph-reachability-solver.md
grep -L "vmlinux\|main kernel image" README.md verification/pc-control-proofs/README.md
grep -n "cannot corrupt native CPU registers" advisories/01-in-qubes-threat-model-qsb/03-HIGH-*.md advisories/02-outside-threat-model-worth-fixing/21-MEDIUM-*.md
```

Then `cd verification/pc-control-proofs && sha256sum -c SHA256SUMS.txt` should report every entry `OK`.

C2, C4 and C5 are wording choices that a pattern cannot check. They need a short read of the edited lines.

---

## 5. Cleanup

Scratch files were under `/tmp/pc_rev_fable5_work` on the AWS host and have been removed. The suite cleaned its own temp directories. No file under `tracker-wt` was modified. This review file is outside `tracker-wt`.
