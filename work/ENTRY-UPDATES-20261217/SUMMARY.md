# ENTRY-UPDATES-20261217: update path into dom0 and the R4.3 dom0 kernel branches

Internal lane summary. No new security finding, one lead, one non-security note. Nothing was queued, posted or mailed; the verifier ENTRY-UPDATES-20261217-ver decides what is confirmed.

The update path into dom0 is the best-covered part of the audit. Of its 33 entry points, 24 already had a line-level record (EXP-U1, EXP-U1b, EXP-U7, EXP-U62, EXP-U72 and their verifiers, the tracker's h04 third pass and full-TCB proof, EXP-U3 and EXP-U48 for firmware, EXP-U25 for dist-upgrade, R1-254-REWORK for our #254). The other 9 were read now and held up (for three of them, U10, U11 and U17, earlier records covered only part of the handler). They are small handlers, mostly new on `main` (#254's key exporter, the reboot check, the agent-version switch) or plain configuration (repository files and keys). The kernel half had the real gap. R4.3 ships `kernel-612` and `kernel-612-qubes-vm` (6.12.x), whose Xen code no lane had looked at beyond XSA-544 to 547. Its Xen back ends and front ends match 6.18.68 except for refactors, and every XSA- or CVE-tagged Xen fix since v6.12 is in it. But the netback race that EXP-U69 mailed to the Xen security team tonight is in its signed shipped module too, and the mail doesn't name 6.12 (lead LX-01). The `stable-6.6` and `stable-6.1` branches ship for no supported release: R4.2 ended on 2026-06-21 and no R4.3 repository carries them. So the backport comparison the brief asks for applies to no shipped build.

## Counts

| What | Count |
|---|---|
| Entry points in scope (INVENTORY.md) | 37: 33 on the update path (dom0 updates 22, templates 7, other channels 4) and 4 kernel rows |
| Already reviewed line by line (record named per row) | 26 (24 update-path rows, K1, K2) |
| Reviewed now | 11: U07, U10, U11, U14, U16, U17, U18, U21, U22, K3, K4 |
| Leads | 1: LX-01 (EXP-U69-01 also in `kernel-612` 6.12.122) |
| Findings (new, security) | 0 |
| Non-security notes | 1: N-01 (`kernel-612` lacks the xenbus early-hotplug deadlock fix, `bug:low`, tracker only) |
| Rows without a verdict | 0 |

## What was done, and by which model

All steps ran on Claude Opus 5.5 (`anthropic/claude-opus-5-5`). `out.jsonl` on aws2 at 20:09Z has 338 finished assistant messages, all from that model, and 0 errored or refused ones, so the refusal fallback (Gemini 4 Neon) never answered. No fix code was written and no submitted text was prepared.

| Step | Model |
|---|---|
| Inventory of entry points from code and default policy, both branches | Claude Opus 5.5 |
| Evidence mapping against lane records, the coverage map and the tracker | Claude Opus 5.5 |
| Review of the 9 update-path rows without a record | Claude Opus 5.5 |
| Kernel branch inventory from the yum indexes, builder configs and the supported-releases page | Claude Opus 5.5 |
| 6.12 against 6.18 comparison: Qubes patch sets, fix-tagged commits, full Xen back-end and front-end delta | Claude Opus 5.5 |
| LX-01 source, shipped-binary and configuration checks; N-01 source check | Claude Opus 5.5 |
| Duplicate searches; INVENTORY.md, FINDINGS.md, findings.json, SUMMARY.md | Claude Opus 5.5 |

## Evidence tiers used

- Update path: source reading on both branches at the commits in INVENTORY.md, plus the earlier lanes' live and harness records. No new live run. Nothing found needed one.
- LX-01: source comparison plus disassembly of the signed shipped packages `kernel-612-modules-6.12.122-1` and `kernel-modules-6.18.68-1`, plus `/boot/config-*` from the signed `kernel-612-6.12.122-1` and `kernel-6.18.68-1` packages. The use-after-free itself rests on EXP-U69's runs on 6.18; it wasn't run on 6.12.
- N-01 and K3: source (patch files, git history, upstream tags).

## Hosts and versions

- aws2 (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`): this lane, the linux-stable clone and the package checks.
- aws (lab host, boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`): clones in `/srv/qubes-lab/repos` (fetched 17 Dec 08:59 to 18:26 UTC), lane records, tracker (read only).
- aws3 and aws4: ssh timed out at 19:31Z. perf2bm, perf3bm and the standing nested labs were not used. No VM or lab was started, so there is nothing to remove.
- Linux: my blobless shallow clone of linux-stable (`linux-6.12.y`, `linux-6.18.y` since 2024-11-10, tags v6.12, v6.18, v6.12.122 `d55bde465369`, v6.18.68 `a3c82e3f4eda`, v7.3.9 depth 1) at `/srv/lanes/ENTRY-UPDATES-20261217/scratch/linux.git` on aws2, 1.1 GB. `scripts/fetch-linux.sh` rebuilds it in about 8 minutes. It can be deleted once ENTRY-UPDATES-20261217-ver is done.
- Packages read: yum.qubes-os.org `r4.3/current-testing/host/fc41`, all signed with the Qubes 4.3 key `7f3fada4`; sha256 values are in `logs/lx01-binary.log` and `logs/lx01-config.log`.

## Not covered

- No live run on 6.12 for LX-01; FINDINGS.md says how to reuse EXP-U69's bare-metal harness. `kernel-612` 6.12.118-1 in R4.3 `current` was not disassembled. Only 6.12.122-1 (current-testing) was.
- `arch/x86/xen` (dom0's own PV code) was checked between 6.12.122 and 6.18.68 only through fix-tagged and fix-like commits, not as a full line-by-line delta. Its delta is large and mostly the MSR API rework.
- `createrepo_c`, `libsolv` and `dnf5` parsers were not fuzzed. They see only packages signed by a trusted key (U07, U08), as EXP-U1 recorded.
- No GitHub API calls beyond one anonymous search (N-01 duplicate check).

## Duplicate checks

LX-01: `JUDGE-QUEUE/done/EXP-U69-netback-zc-mail.md` and its mail text (no 6.12), the tracker's `docs/submissions.md`, JUDGE-QUEUE `items`, `claimed`, `done`, `held`, the tracker proofs, and all lane records. N-01: an anonymous qubes-issues search (only #4042, unrelated), `docs/submissions.md`, the tracker. Neither duplicates an earlier item.

## Style check

No submission text, commit, mail, advisory or proof README was prepared, and nothing was queued, so `style-check` was not run. If N-01 becomes a tracker note after verification, its text needs `--kind issue`.

## Files (lane dir on aws)

- `INVENTORY.md`, `FINDINGS.md`, `findings.json`, `SUMMARY.md`, `STATUS`, `NOTES.md` (skills line, hosts).
- `logs/`: `yum-kernels.log`, `yum-kernels-newest.txt` (kernel packages per repository), `kpatches.out` (Qubes patch sets per branch), `compare612.json` and `compare612-summary.txt` (fix commits), `backend-612-618.diff`, `frontend-612-618.diff`, `lx01-source-compare.txt`, `lx01-binary.log`, `lx01-func-kernel-612-modules-6.12.122-1.txt`, `lx01-func-kernel-modules-6.18.68-1.txt`, `lx01-config.log`, `kconfig-preempt.txt`, `n01-xenbus.txt`, `policies-repos-qvmtemplate-distupgrade.txt`, `evidence-search-grep.txt`, `fetch-linux.log`.
- `scripts/`: `compare612.py`, `fetch-linux.sh`, `lx01-binary.sh`, `lx01-config.sh`, `yum-kernels.sh`, `kpatches.sh`, `w2.sh` (policies, repository files, dist-upgrade calls), `grep1.sh` (evidence search), `export.sh` (source export).

## For the verifier

- Re-run LX-01: `bash scripts/lx01-binary.sh` and `bash scripts/lx01-config.sh` (each downloads two to four signed packages and prints the function disassembly and build configuration).
- Re-run the 6.12 comparison: `bash scripts/fetch-linux.sh`, then `python3 scripts/compare612.py` inside the clone.
- The update-path verdicts can be checked against the file:line references in INVENTORY.md on the aws clones at the listed commits.
