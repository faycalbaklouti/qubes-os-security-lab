# XEN-WAVE-TRIAGE-B7-20261222: Summary

`skills loaded: clear-human-communication, qubes-description-quality 2026-12-22T12:27Z`

Skeptical triage and priority judgement of eight live-reproduced Xen per-file review findings (`X44-0147R-02`, `X44-0147R-04`, `X44-0147R-06`, `X44-0275-01`, `V-033-01`, `X43-0013-01`, `X43-0020-01`, `X43-0112-01`) from lab lanes `XL-055`, `XL-040`, `XL-039`, `XL-035`, `XL-036`, and `XL-043`. Every finding was verified directly against `r44` (`Xen 4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches), `r43` (`Xen 4.19.6` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches), upstream `xen.git` (`staging` `779c0514aa`, `stable-4.22` `59e7e39179`, `stable-4.21` `5304bfb157`, `stable-4.20` `fd2ecf4e2b`, `stable-4.19` `f671f965a5`), and mainline Linux PV dom0 where dom0 reachability affected severity. Nothing was posted, mailed, pushed, or queued.

## Counts per route

Eight leads triaged. Two leads carry two routes (`X44-0275-01`: `xen-security + qubes-issue`, and `X44-0147R-02`: `xen-devel + qubes-issue`), and one lead (`X43-0112-01`) is deduplicated into `X44-0343-01` from `XEN-WAVE-TRIAGE-B4-20261221` / `XEN-WAVE-TRIAGE-B4-FIX-ASTRA`:

| Route | Count | Leads |
|---|---:|---|
| `xen-security` | 2 | `X44-0147R-06`, `X44-0275-01` |
| `qubes-issue` (strictly `sec:*` under 21 Dec Qubes rule) | 3 | `X44-0147R-02`, `X44-0275-01`, `X43-0013-01` (all `[sec:low]`, Minor bug report template) |
| `xen-devel` (stub-domain-privileged public bugs per Xen `AGENTS.md` 5.1) | 2 | `X44-0147R-02`, `X43-0020-01` (also covering `r44` wave twins `X44-0038-01` and `X44-0108-01`) |
| `qubes-patch` | 0 | - (all defects are in upstream Xen C code, with `X43-0013-01` exposed in Qubes 4.3 by `qubes-vmm-xen` `config:82` `CONFIG_XENOPROF=y`, handled via its `qubes-issue`) |
| `tracker-note` | 2 | `X44-0147R-04`, `V-033-01` |
| `hold` | 0 | - |
| `duplicate` | 1 | `X43-0112-01` (duplicate of `X44-0343-01` in `R/XEN-WAVE-TRIAGE-B4-FIX-ASTRA/FACTS-X44-0343-01.md`) |

## Counts per `kind:priority` (Qubes OS threat model)

| `kind:priority` | Count | Leads |
|---|---:|---|
| `sec:high` | 0 | - |
| `sec:mid` | 1 | `X43-0112-01` (duplicate of B4 `X44-0343-01`, already routed to `xen-security + qubes-issue`) |
| `sec:low` | 3 | `X44-0147R-02` (`xen-devel + qubes-issue`), `X44-0275-01` (`xen-security + qubes-issue`), `X43-0013-01` (`qubes-issue`) |
| `bug:mid` | 0 | - |
| `bug:low` | 4 | `X44-0147R-04` (`tracker-note`), `X44-0147R-06` (`xen-security`), `V-033-01` (`tracker-note`), `X43-0020-01` (`xen-devel`) |

## Key triage findings and skeptical corrections

1. **`X44-0275-01` (`sec:low`, `xen-security + qubes-issue`, `FACTS-X44-0275-01.md`):** Reproduced 14/14 runs in `XL-040` across bare-metal Qubes OS 4.3.2 (`xen-hypervisor-4.19.6-9.fc41` on Intel `perf2bm` and AMD Zen 5 `amd1bm`) and nested `r44`/`r43` builds (all KSM off). Stale physical `%dr6` leaks and injects 2 to 6 debug status bits across domains into PV64 `#DB` handlers under default IDT delivery (`V-037-01` Xen-context execute-breakpoint variant was refuted live on all three CPUs).
2. **`X44-0147R-02` (`sec:low`, `xen-devel + qubes-issue`, `FACTS-X44-0147R-02.md`):** Commit `4f78438b45` (`RELEASE-4.19.0`) split `PHYSDEVOP_map_pirq` (`d->pci_lock` + `d->event_lock`) from `pci_conf_write_intercept()` and `pci_restore_msi_state()` (`pcidevs_lock()` only). Because `PHYSDEVOP_map_pirq` requires `XSM_DM_PRIV` stub-domain privilege and `qemu-xen` serializes guest config writes under its global lock, Xen `AGENTS.md` 5.1 Step 1 routes the upstream report publicly to `xen-devel`, while under the Qubes threat model a compromised default `sys-net-dm` or `sys-usb-dm` stub domain reaches hypervisor Ring-0 list corruption and heap UAF (`[sec:low]`).
3. **`X43-0013-01` (`sec:low`, `qubes-issue`, `FACTS-X43-0013-01.md`):** Upstream Xen turned `CONFIG_XENOPROF` off by default behind `if EXPERT` in `RELEASE-4.18.0` (`08e2372c65`) and deleted `xenoprof` in `4.22.0` (`69e8aaf9cc`), so `AGENTS.md` 5.1 excludes it from upstream Xen security support. Qubes OS 4.3 remains exposed because `QubesOS/qubes-vmm-xen` `release4.3` `config:82` sets `CONFIG_XENOPROF=y`, letting a compromised PV64 stub domain crash release Xen 4.19.6 in `<= 1.0 s` (`XL-035`, 3/3 PV64+HVM64 runs, KSM off) and reach source-verified Ring-0 `d->xenpage_list` double-insertion corruption, refuting the 13 Dec "no security impact" conclusion of tracker `proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option`.
4. **`X44-0147R-06` (`bug:low`, `xen-security`, `FACTS-X44-0147R-06.md`):** Symmetric `__pci_enable_msix()` counterpart to our 17 Dec `security@xenproject.org` report on `__pci_enable_msi()` (`RECHECK.md` item 12 / advisory `87-LOW`). `XL-055` proved an unprivileged HVM guest via stock `qemu-xen-4.22.0` builds the mixed `[MSI, MSI-X]` `pdev->msi_list`. Auditing mainline Linux PV dom0 (`arch/x86/pci/xen.c`, `drivers/pci/msi/msi.c`) showed Linux PV dom0 skips `PHYSDEVOP_restore_msi[_ext]` when `dev->msi_enabled` and `dev->msix_enabled` are `0` in dom0 (the case for `qemu-xen` HVM passthrough), which is disclosed transparently in `FACTS-X44-0147R-06.md` so upstream fixes both symmetric functions together.
5. **`X43-0020-01` (`bug:low`, `xen-devel`, `FACTS-X43-0020-01.md`, canonical for `X44-0038-01` and `X44-0108-01`):** `XL-036` Path B reproduced `0x5a5a5a5a5a5a5a5a` poisoned freed intermediate EPT reads inside `ept_next_level()` across 3/3 `r43` boots and 1/1 `r44` boot under `xc_domain_destroy(target)`, while `XL-036` Path A (`0/60` `r43` and `0/20` `r44` overlaps) and a full `libxl` call-graph check confirmed `libxl__domain_destroy()` pauses the registered PV64 stub domain synchronously before target `p2m_teardown()` runs. Routed as a public defense-in-depth report to `xen-devel` with no `qubes-issues` ticket.
6. **`X44-0147R-04` (`bug:low`, `tracker-note`) and `V-033-01` (`bug:low`, `tracker-note`):** Corrected `X44-0147R-04`'s origin from XSA-237 to `082fdc6ce8` / `484d7c852e` (`RELEASE-4.6.0`); reaching `!memory_decoded(pdev)` required `permissive=1` FLR or dom0 `setpci`, and VT-d interrupt remapping blocked the freed vector with an IRTE `Present=0` fault only. For `V-033-01` (already fixed in `4.20`+ by `4f14d97a62` / `76b359a878` / `207e11f04f`), `XL-039` confirmed `APIC_TMICT` wraps on `4.19.6` and refuted `XV-033`'s CPU-stall hypothesis (at most one early LAPIC timer interrupt before live `NOW()` clamps to `UINT32_MAX`).
7. **`X43-0112-01` (`duplicate of X44-0343-01` in `R/XEN-WAVE-TRIAGE-B4-FIX-ASTRA/FACTS-X44-0343-01.md`):** Deduplicated to prevent a duplicate mail or `qubes-issues` ticket. Note for the `X44-0343-01` writer lane: `XL-043` ran the read-only `rdmsrl(MSR_SPEC_CTRL)` probe across 3 `Xen 4.19.6` (`r43`) release reboots as well as 4 unmodified `r43` QMP boots (KSM off), directly confirming `rdmsr_spec_ctrl = 0x00000003` on CPU 0 versus `0x00000403` on CPUs 1-3 on `4.19.6` (filling the `4.19.6` direct-register gap noted in `B4-REV`).

## Style check and hygiene notes

Ran `~/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo QubesOS/qubes-issues` and a regex secret/IP/AWS-ID scan across `TRIAGE.tsv`, `TRIAGE.md`, and all five `FACTS-*.md` files:
- Zero secrets, IP addresses, or AWS instance IDs appear anywhere.
- Zero em-dashes, en-dashes, or prose semicolons remain in `TRIAGE.tsv`, `TRIAGE.md`, or the five `FACTS-*.md` files, and zero `bold-label`, `W5`, or `W6` warnings remain in the five `FACTS-*.md` files.
- As in `B2-CL` and `B4`, the remaining `style-check` findings on these internal fact sheets are expected public-post checks (`disclosure` trailer absent because writer lanes append it, `model-name` in the header and `Model record` tables required for writer disclosures, `internal` lane IDs and required `nested lab` / `KSM` evidence-tier strings, `template` headings, and `W11` / `S11` / `S6` / `W12` code-table and verification-step density that writer lanes rewrite into reader prose).
- One anonymous GitHub Search API call (`repo:QubesOS/qubes-vmm-xen+reprogram_timer`) hit the shared 60/hour unauthenticated rate limit after 10 successful searches; `qubes-vmm-xen` patch manifests (`meta/r43/patches.tsv`, `meta/r44/patches.tsv`) and `GITHUB-SNAPSHOT` were verified directly instead.

## Model record (from session transcript)

Verified from `PI_SESSION_FILE` (`2026-12-22T12-00-20-427Z_01a29d9f-b9ca-7c26-a958-46f8c89dbd6a.jsonl`) and `/srv/lanes/XEN-WAVE-TRIAGE-B7-20261222/out.jsonl`:

| Step | Model |
|---|---|
| Reading finder, verifier, lab, `RECHECK`, and prior triage records; local `r44`/`r43` source checks; upstream `xen.git` clone, `AGENTS.md`/`SUPPORT.md` review, `xsa.json`, 2026 `xen-devel` 19,395-subject scan, and `QubesOS/qubes-issues` searches (28 assistant turns) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, `xhigh`) |
| Transient gateway-error failover (no refusal): Kconfig `XENOPROF` / MSI / `DR6` commit-history verification, mainline Linux PV dom0 `restore_msi` and `xen-pciback` audit, `libxl__domain_destroy` call-graph audit, exact 5-tree line-span verification, judgement, `TRIAGE.tsv`, `TRIAGE.md`, 5 `FACTS-*.md` sheets, `style-check` pass, `SUMMARY.md`, and `STATUS` (43+ assistant turns) | Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`) |

Because the finder, lab, and triage steps ran on Gemini models while all six source-verifier lanes (`XV-R01`, `XV-037`, `XV-033`, `XV-028`, `XV-029`, `XV-049`) ran 100% on `anthropic/claude-opus-5-5`, the orchestrator should run a second-family (Claude or GPT) review of `XEN-WAVE-TRIAGE-B7-20261222` before dispatching Claude writer lanes on the five approved fact sheets.

## Deliverables in `R/XEN-WAVE-TRIAGE-B7-20261222/`

- `TRIAGE.tsv` (header + 8 lead rows, 11 tab-separated columns)
- `TRIAGE.md`
- `FACTS-X44-0147R-02.md`
- `FACTS-X44-0147R-06.md`
- `FACTS-X44-0275-01.md`
- `FACTS-X43-0013-01.md`
- `FACTS-X43-0020-01.md`
- `SUMMARY.md`
- `STATUS`
