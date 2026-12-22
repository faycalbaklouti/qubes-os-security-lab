# XEN-WAVE-TRIAGE-B12-20261222: Summary

`skills loaded: clear-human-communication, qubes-description-quality 2026-12-22T17:27Z`

Read-only skeptical triage and priority review of the four newly live-reproduced `libxl` findings from `R/XL-027N/LAB.md` (`X44-0216-01`, `X44-0218-01`, `X44-0218-02`, and `X44-0219-03`, with wave duplicate `X44-0220-01` already merged into `X44-0219-03`). No upstream repository was edited, no VMs were started, no subagents were spawned, and nothing was pushed, posted, commented, queued, or mailed.

## Counts

| Route | Count | Leads |
|---|---:|---|
| `xen-security` | 3 | `X44-0216-01` (also `qubes-issue`, `sec:low`), `X44-0218-01` (`bug:mid`), `X44-0218-02` (`bug:low`, pair with `X44-0218-01`) |
| `xen-devel` | 1 | `X44-0219-03` (also `qubes-issue`, `sec:low`, Qubes 4.4 / Xen 4.20+ only; merged wave dup `X44-0220-01`) |
| `tracker-note` | 0 | none |
| `duplicate` | 0 | none (all four leads are novel upstream defects; `r43` wave copies `X43-0064-01`, `X43-0066-01`, `X43-0066-02` and merged `X44-0220-01` are recorded in `TRIAGE.tsv`) |

Companion Qubes tickets (`qubes-issue`, 21 Dec rule): 2 Minor bug reports (`X44-0216-01` `[sec:low]` after the `security@xenproject.org` mail, `X44-0219-03` `[sec:low]` for Qubes 4.4 / Xen 4.22 only). `X44-0218-01` (`bug:mid`) and `X44-0218-02` (`bug:low`) do not get `QubesOS/qubes-issues` tickets.

## Key triage conclusions

1. All four leads are novel upstream `libxl` bugs unfixed on `origin/staging` (`5f0b358185`) and active stable branches:
   - `X44-0216-01`: `e3f606ca1a05` + `77b595836bfd` (`RELEASE-4.12.0+`, `stable-4.17..4.22`, `r44`, `r43`).
   - `X44-0218-01`: `a0eaa86e7537` (`RELEASE-4.4.0+`, `stable-4.17..4.22`, `r44`, `r43`).
   - `X44-0218-02`: `a0eaa86e7537` (`RELEASE-4.4.0+`) and `536ec5f13c06` / `508e8d82a528` (`RELEASE-4.9.0+`, `stable-4.17..4.22`, `r44`, `r43`). Distinct from Qubes downstream patch `0605`/`0606` (`V-023-01` in `B5-NEON`).
   - `X44-0219-03`: `a18b50614d97` (`RELEASE-4.20.0+`, `stable-4.20..4.22`, `r44` only, `r43` / `4.19` rejects stubdom `cdrom-insert`).
2. `X44-0216-01` routes to `xen-security + qubes-issue` (`sec:low`): matches `XSA-368` (`CVE-2021-28687`) toolstack precedent (`AGENTS.md` 5.1 steps 1-3 yes). On Qubes OS 4.3 and 4.4, Qubes patches `0610`/`0612`, `0616`/`0618`, and `1003` make `rename()` fail with `ENOENT` unconditionally on any default HVM guest (`sys-net`, `sys-usb`) requesting `SHUTDOWN_soft_reset`, causing dom0 `virtxend` to execute `close(0)` and suffer cross-fd writes on subsequent opens and soft resets. `FACTS-X44-0216-01.md` keeps the C-harness and unmodified-upstream source-only caveats explicit.
3. `X44-0218-01` routes to `xen-security` (`bug:mid`, no `qubes-issue`): any unprivileged networked guest cycling its own writable frontend `vif/0/state` drives a permanent heap leak in supported driver-domain `xl devd`, proven live end to end on bare-metal Qubes OS 4.3.2 (`+1,388 kB` in `5.55 s`, ~`250 kB/s`, zero reclamation after shutdown) and 3/3 on nested `r44`/`r43`.
4. `X44-0218-02` routes to `xen-security` alongside `X44-0218-01` (`bug:low`, no `qubes-issue`): upstream heap UAF read/write on freed 144-byte `nested_ao->gc` in the exact same `backend_watch_callback()`/`remove_device()` `nested_ao` lifecycle, reachable on upstream Xen via a guest-timed `!state` TOCTOU race during dom0 teardown. `FACTS-X44-0218-02.md` states plainly per `AGENTS.md` 5.3 that `XL-027N` proved the Valgrind UAF via Qubes patch `0605`/`0606` (not shipped in stock Qubes 4.3.2 VM templates), did not race `!state` live, and observed uninstrumented stock `xl devd` surviving 10 cycles.
5. `X44-0219-03` routes to `xen-devel + qubes-issue` (`sec:low`, Qubes 4.4 / Xen 4.22 only): malicious triggering requires a compromised device-model stub domain, which Xen `AGENTS.md` 5.1 Step 1 excludes from `security@xenproject.org` and routes publicly to `xen-devel` per 5.5. Under Qubes OS's threat model, stubdomain -> dom0 `virtxend` heap UAF and deterministic stock `SIGSEGV` (`3/3` Variant (b), `1/1` Variant (a)) crosses an explicit isolation boundary, reachable in Qubes 4.4 via `qvm-block attach --option devtype=cdrom --option frontend-dev=xvdd` (verified directly in `libvirt` `v10.5.0`/`v12.8.0` `libxl_driver.c` and `qubes-core-admin` `qubes/ext/block.py`).
6. Cross-family and writer-model note: `XF44-0216`/`0218`/`0219`/`0220`, `XL-027N`, and this triage lane ran on Gemini 4 Neon (`xhigh`), while `XV-023` ran 100% on Claude Opus 5.5. Any second-family triage review and all downstream mails, Qubes issues, and proof READMEs must be written by a Claude or GPT prose writer (never Gemini).

## Style check and hygiene

Ran `~/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo QubesOS/qubes-issues` and a secret, IP-address, AWS-instance-ID, non-ASCII, dash, and 11-column `TRIAGE.tsv` schema check across all eight deliverables (`TRIAGE.tsv`, `TRIAGE.md`, `FACTS-X44-0216-01.md`, `FACTS-X44-0218-01.md`, `FACTS-X44-0218-02.md`, `FACTS-X44-0219-03.md`, `SUMMARY.md`, `STATUS`). Zero secrets, IP addresses, AWS instance IDs, non-ASCII characters, em-dashes, en-dashes, bold-label list items, prose semicolons, or `W5`/`W6` warnings remain. The remaining `style-check` findings on these internal triage notes are expected public-post rules (`disclosure` trailer, `model-name` in the required model record, `internal` lane/host/KSM identifiers, `template` headings, and `W11`/`S11`/`S6`/`W12` code-reference density that downstream prose writers rewrite).

## Model record (from this lane's transcript)

Verified from `PI_SESSION_FILE` (`/root/.omo/agent/sessions/--srv-lanes-XEN-WAVE-TRIAGE-B12-20261222--/2026-12-22T17-21-44-770Z_01a29ec5-fb41-7ba7-8fdd-22cd9d0c2e69.jsonl`): 100% of assistant turns ran on `ai-gateway/gemini/gemini-4-neon` (`xhigh`), with zero refusal fallbacks and zero subagents.

| Step | Model |
|---|---|
| Reading `XL-027N` (`LAB.md`, `SUMMARY.md`, raw logs), `XV-023` (`VERIFY.md`, `VARIANTS.md`), `XF44-0216/0218/0219/0220`, `REPORTS.md`, `xen-AGENTS.md`, and `B5..B11` triage records | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Upstream `xen.git` clone (`staging` `5f0b358185`, `stable-4.17..4.22`), `r44`/`r43` source inspection, introducing-commit history, `SUPPORT.md`, `MAINTAINERS`, and `libvirt` `v10.5.0`/`v12.8.0` + `qubes-core-admin` caller audit | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Duplicate searches (`xsa.json` 550 XSAs through `XSA-552`, `XSA-368` full text, `xsa-history.tsv`, `xen-devel` 30 monthly indices `2024-07..2026-12`, `ACTIONS.md`, `JUDGE-QUEUE`, `submissions.md`, `QubesOS/qubes-issues`, `B1..B11`, `XF43-*`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Transcript audit, writing `TRIAGE.tsv`, `TRIAGE.md`, four `FACTS-<id>.md` sheets, `SUMMARY.md`, and `STATUS`, running validation, and syncing to `aws` | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |

## Deliverables in `R/XEN-WAVE-TRIAGE-B12-20261222/` on `aws`

- `TRIAGE.tsv`
- `TRIAGE.md`
- `FACTS-X44-0216-01.md`
- `FACTS-X44-0218-01.md`
- `FACTS-X44-0218-02.md`
- `FACTS-X44-0219-03.md`
- `SUMMARY.md`
- `STATUS`
