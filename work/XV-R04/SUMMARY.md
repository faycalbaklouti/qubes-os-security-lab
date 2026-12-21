# XV-R04 summary: second review of XF43-0091-R (chunk X43-0091, r43 pmstat.c)

I re-checked the four leads that the Gemini 4 Neon redo lane XF43-0091-R noted in `xen/drivers/acpi/pmstat.c` of r43 (Xen 4.19.6, release4.3 rel 9). All four are real defects. Under Qubes defaults only dom0 reaches them: dom0 racing its own `xenpm` call against CPU hotplug, core parking or a P-state upload, or dom0 uploading a P-state table that no firmware has. So none is a security issue, none needs a lab test, and each one repeats a record that a verifier has already judged. Three are still in r44 and dev-qubes. X43-0091R-02 exists only in r43, because upstream fixed it for 4.21 (09c316130b).

The variant search found no new location. The lane has no clean rows, and its two no-lead rows hold up. Its ledger passes the gate but was written in one go. No sampled row is wrong, so REDO.tsv has only its header. Nothing was queued and no proof folder was prepared.

Every verdict comes from reading the code. I ran no test and wrote no test or demonstration code.

skills loaded: qubes-code-quality repository guide `references/repos/xen.md` 2026-12-21T09:17Z. The SKILL.md files of qubes-code-quality, qubes-description-quality and clear-human-communication were fetched at 08:56Z, but I read only their headers. This lane writes no patch, commit message, submitted text, tracker note or proof README, so they don't apply, and style-check was not run. No compaction happened.

## Verdict counts

| Verdict | Leads | Variants (V-R04-xx) |
|---|---:|---:|
| refuted | 0 | 0 |
| code-note | 0 | 0 |
| needs-lab | 0 | 0 |
| confirmed-source | 0 | 0 |
| duplicate | 4 | 0 |
| total | 4 | 0 |

On its own, each of the four duplicates is a code-note in my reading. What they point at:

| Lead | Earlier record | Its verdict |
|---|---|---|
| X43-0091R-01, lock re-initialised while `do_get_pm_info()` holds it | X43-0095-06 (r44: X44-0300-02) | XV-042: duplicate X44-0300-02; XV-039 checked X44-0300-02 |
| X43-0091R-02, 32-bit `count * count` under the Px statistics reset | X43-0095-02 | XV-042: code-note, r43 only |
| X43-0091R-03, `affected_cpus` filled from a mask that can grow | X43-0091-02 (r44: X44-0300-01) | XV-041: duplicate X44-0300-01 |
| X43-0091R-04, `do_pm_op()` uses the policy with no lock against CPU offline | X43-0091-01 (r44: X44-0300-01; cpufreq core: X43-0095-05) | XV-041: duplicate X44-0300-01 |

The first review of this chunk, XF43-0091, has XV-041 verdicts for its two leads, so I didn't repeat them.

## Corrections to the reviewer's reasoning

None of these changes a verdict. VERIFY.md has the line references.

| Lead | Claim | What the code shows |
|---|---|---|
| X43-0091R-01 | the lock reset leads to a use after free of `pxpt` | What follows for certain is a lost lock: the next locker spins forever. In both triggers the reader finds no statistics and returns `-ENODATA`. `cpufreq_add_cpu()` works only on a CPU without a policy, and teardown frees the statistics before the policy. The use after free needs a second `cpufreq_add_cpu()` for the same CPU and a teardown in the same window. |
| X43-0091R-01 and -04 (ledger rows, notes) | without `get_cpu_maps()`, `on_selected_cpus()` can spin forever on a CPU that went offline during the sysctl | The target can't leave `cpu_online_map` during the sysctl. That happens only inside `stop_machine_run()`, which first waits for every other online CPU to run its tasklet, including the CPU that runs the sysctl. |
| X43-0091R-02 | the reset writes zeroes from address 0x10 | On x86, `ZERO_BLOCK_PTR` is `0xBAD0BAD0BAD0BAD0`, so the first write faults; 0x10 is Linux's `ZERO_SIZE_PTR`. The governor's statistics update writes through the same table first. |
| X43-0091R-03 (and XV-041's reach note for X43-0091-02) | powernow refuses a shared policy with more than one CPU | Its weight check runs only for the first CPU of a domain, which always sees one CPU. Later CPUs join in `cpufreq_add_cpu()` without the driver, so the overflow can also happen with powernow, the default AMD driver in r43. |

The reach depends on the driver. On Intel, Qubes patch 1016 registers only HWP by default. Under HWP the Px statistics sysctls return `-EOPNOTSUPP`, so X43-0091R-01 and -02 need an AMD host (powernow), or Intel with `cpufreq=xen`. X43-0091R-03 needs a shared SW_ALL or SW_ANY policy. X43-0091R-04 happens with any Xen driver.

## Spot check and ledger

`spotcheck-sample.txt` has the commands and their outputs, and `ledger-check.txt` has the gate runs.

- LEDGER.tsv has 8 rows: 6 `lead`, 2 `unreachable` and 0 `clean`. `shuf -n 3 --random-source=<(yes R04)` over the clean rows returns nothing. In a D0 chunk the no-defect verdict is `unreachable`, so I sampled those rows instead, as XV-041 did for its D0 chunks. `shuf -n 3` and `-n 6` both return the same two rows, `read_scaling_available_governors` and `acpi_set_pdc_bits`. Both verdicts hold, so the sample agrees 2 of 2 (SPOTCHECK.tsv).
- `ledger_check.py X43-0091` prints `OK X43-0091 rows=8` on aws2 and on the lab host, for the same file (sha256 `5f0b4345...`).
- LEDGER.times puts all 8 rows at 08:47:20Z, 19.0 min into a 22.1 min session (08:28:17Z to STATUS at 08:50:22Z). The transcript shows one tool call (out.jsonl record 5866) that deleted both files and wrote every row of both. So the ledger was written in one go, and both sampled rows say so. The brief adds such a lane to REDO.tsv only when a sampled row is wrong, and neither is.
- The redo answers XV-041's REDO item for the XF43-0091 `do_get_pm_info` row. The row is now a lead, and FINDINGS.md:277 names the wrapped `usable` count (V-041-02).
- The `do_get_pm_info` and `do_pm_op` rows repeat the refuted `on_selected_cpus()` claim in their reasons. Their verdict `lead` is right, so I note it here instead of adding a redo.
- Every row lists `none` under untrusted inputs, which agrees with my reading: no guest, stub domain or driver domain supplies any value here.

## Items for the orchestrator

Nothing new to queue. Under the 14 Dec rule for non-security findings these stay tracker notes, and the earlier r43 and r44 records listed above already hold all four. One fix covers three of them: serialise the pm sysctls against CPU hotplug and pminfo upload, and set up the statistics lock once instead of on every `cpufreq_statistic_init()`. The fourth (X43-0091R-02) is a backport of 09c316130b to R4.3.

## Newer code and earlier reports

dev-qubes is `119f9b8f47` on the lab host. `xsa-history.tsv` lists no XSA for `pmstat.c`, `pm-op.c`, `utility.c` or `cpufreq.c`, and the public index https://xenbits.xen.org/xsa/xsa.json (XSA-1 to XSA-552) has no cpufreq or power-management advisory. The tracker (`5d6126390`) has these functions only in the lane records under `work/`. `docs/submissions.md` and the JUDGE-QUEUE have nothing on them.

## Model record

| Step | Model |
|---|---|
| reading the four leads and their code; reach, newer code, XSA and duplicate checks | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| variant search (13 xenidx runs and the greps) | Claude Opus 5.5 |
| spot check, ledger gate, LEDGER.times and transcript check | Claude Opus 5.5 |
| VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md, STATUS | Claude Opus 5.5 |

Source: `PI_MODEL=claude-opus-5-5`, and all 238 assistant-message records in this lane's `out.jsonl` name `anthropic/claude-opus-5-5`. No refusal happened, and no fallback model answered. Both reviewer lanes ran only on `ai-gateway/gemini/gemini-4-neon` (90 records in XF43-0091, 140 in XF43-0091-R), so this review comes from another model family.

## Hosts

- aws2 `qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636: reads of the r43 and r44 trees, the xenidx runs, the ledger gate, the XSA index.
- lab host aws, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88: dev-qubes reads, tracker and lane-record searches, the ledger gate, this lane dir.

I started no VM and ran no CPU-heavy job on aws.

## Files

VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv (header only), SUMMARY.md, STATUS, plus `xenidx-runs.txt`, `spotcheck-sample.txt` and `ledger-check.txt`.
