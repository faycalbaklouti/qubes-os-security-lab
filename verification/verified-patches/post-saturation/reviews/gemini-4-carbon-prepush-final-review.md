> **Published copy.** Copied on 8 December 2026. This is the final pre-push audit by `gemini-4-carbon` of the staged repository update; its required edits (`P1`–`P4`) and optional edit (`M1`) are applied in this tree. Source: the lab run directory `verify-carbon-prepush/review.md` (SHA-256 `b6ba046b78030e0151934b0a380b8ffb353ef9f4cec451281baa03b396ecee37`). Only these changes were made: public lab IP addresses and cloud instance IDs were replaced by placeholders, and links to files outside this repository were turned into plain text or re-pointed to the same file in this repository. Inline code that quotes Markdown link syntax is written as an HTML `<code>` element with character references; it reads the same when rendered. Paths under `/srv/qubes-lab/` name lab directories that are not published.

# Final Pre-Push Adversarial Audit of Staged Repository Update (`verify-carbon-prepush`)

| | |
|---|---|
| **Reviewer** | `gemini/gemini-4-carbon` (`ai-gateway`, read-only adversarial pre-push auditor) |
| **Date** | 2026-12-08 (`05:58`–`06:15` UTC) |
| **Target Evaluated** | `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/stage-p401-draft/tree/` (`146 files changed, 12790 insertions(+), 1270 deletions(-)` staged against `HEAD` `2bc39bd2ed7210bfaf0e7a901896f2181679fee0`), plus `stage-p401-draft/SUMMARY.md` and `trace-42-corrected-summary.md` |
| **Prior Reviews Cross-Checked** | `verify-carbon-final-docs/review.md` (`D1`–`D6`), `verify-fable-final-docs/review.md` (`N1`–`N3`, `L1`–`L11`), `verify-fable-p4-placement/review.md` (§4.4, §5.1–§5.3), `verify-carbon-p4-placement/review.md` (§2.2, §3.1–§3.4), `verify-fable-rebase-dec08/review.md` (Rounds 1–2), `verify-fable-p7/review.md` (Rounds 1–8), and `cross-signoff/review.md` (Rounds 1–9) |
| **Write Footprint** | Wrote **only** `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/verify-carbon-prepush/review.md` (ephemeral `git ls-remote` / shallow `git am` checks cleaned in-command; `stage-p401-draft/`, `stage-final-docs/`, `/srv/qubes-lab/tracker/`, `/srv/qubes-lab/repos/`, `live-trace-42/`, and `dom0` untouched; all Git reads ran with `GIT_OPTIONAL_LOCKS=0`) |

---

## 1. Executive Summary & Overall Verdict

**Verdict: `NEEDS-CHANGE` (small documentation-only polish across Markdown index/cross-reference lines; `100%` of the `324` patch files, `20` patch manifests, `48` staged `.patch` promotions, `Trace 41`, `Trace 42`, `20` `:0` PNG screenshots, `reproducers/trace42-gui-p401/*`, `11` newly added sanitized review ledgers, `08-MEDIUM`, split `47-MEDIUM`, and all automated hygiene/claim-bar gates `PASS`).**

1. **Prior Reviewer Findings (`D1`–`D6`, `N1`–`N3`, `L1`–`L11`, and both `Trace 42` Placement Reviews): `CLOSED` (`100%` of substantive items resolved).**
   - Every prior Carbon finding (`D1`–`D6`), every blocking Fable finding (`N1` `QSB-127`/`QSB-128`, `N2` Dec-08 upstream branch moves & rebases, `N3` `P4-01` / Advisory 47 accuracy), all Fable `L1`–`L10` items (plus `L11` in `README.md` & `advisories/README.md`), all 12 mandated sentences and 16 banned-phrase groups of `verify-fable-p4-placement` §5.1–§5.2 & `verify-carbon-p4-placement` §3.4, and all 5 corrections of `live-trace-42/SUMMARY.md` (`trace-42-corrected-summary.md`) are faithfully applied.
   - `08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md` and split `47-MEDIUM-gui-daemon-icccm-titlebar-hide-race-and-workarea-crash.md` are clear, plain-English, accurately ranked, and scrupulously honest about evidence tiers. Every line across all 7 ` ```text ` blocks in `08-MEDIUM` matches `traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt` character-for-character.
2. **Patch, Manifest, Trace, Reproducer & Review-Ledger Integrity (`Check #2`): `PASS` (`100%`).**
   - All `20/20` `SHA256SUMS.txt` manifests under `patches/verified/` verify `324/324` `.patch` files (`1:1`, `0` unlisted, `0` missing); `traces/42-shots/SHA256SUMS.txt` verifies `20/20` PNGs (`0` extraneous text chunks).
   - All `48/48` staged `.patch` files (`89` commits, `0` CRLF) match their dual-PASS SHA-256 outputs byte-for-byte, including all 6 Dec-08 rebased patches and all 4 re-authored `qubes-manager-{main,r43}.patch` files (`From: faycalbaklouti <faycalbaklouti@users.noreply.github.com>`).
   - `reproducers/trace42-gui-p401/{t42_guest_icccm.c,t42_dom0_measure.py,run_trace_42.sh}` match `live-trace-42/` byte-for-byte with zero leaked IPs, hostnames, machine-IDs, or secrets.
   - All `11/11` newly staged sanitized review files under `verification/verified-patches/post-saturation/reviews/` (`24` total review files) cite the exact SHA-256 of their raw `review.md` and differ from the raw texts solely by `<aws-lab-host>` / `<aws-instance>` redactions and 2 relative-path fixes.
3. **Why `NEEDS-CHANGE` Before `git push` (`P1`–`P4`, plus `1` minor wording remnant `M1`):**
   - **`P1` (Broken CommonMark hyperlink syntax in newly added Dec-08 bullet of `patches/verified/README.md:21`):** Two links carry an ASCII space between `]` and `(` — ``[`frontiers/qubes-manager-r43.patch`] (frontiers/qubes-manager-r43.patch)`` and ``[`saturation/s4-dom0-wm-gui/qubes-manager-r43.patch`] (saturation/s4-dom0-wm-gui/qubes-manager-r43.patch)`` — so GitHub-Flavored Markdown renders literal bracketed text instead of clickable links (and regex link checkers skipped them).
   - **`P2` (Residual `14` / `131` / `21` / `322` patch counts & `Traces 26–40` ranges left behind after adding the two `-r43-v434.patch` files):**
     1. Edited `patches/verified/post-saturation/README.md:13` still lists **`14`** patch files for `pass2-unified/` (table sums to `89`), contradicting `pass2-unified/README.md:3` (**`15`**) and `patches/verified/README.md:6,19` (**`90`** total, **`15`** `pass2-unified`).
     2. Edited `patches/README.md:14` still says **`131 newly verified & adversarially reviewed patch files`** for `verified/saturation/README.md`, directly contradicting `patches/README.md:9` (`132 full-saturation`, `324` total) five lines above it; and `patches/README.md:9-10`, `patches/WITHDRAWN.md:3`, `patches/third-pass/README.md:3`, and `patches/fourth-pass/README.md:3` still say `Traces 26–40` / `Traces 39–40` instead of `26–42` / `39–42`.
     3. Staged `README.md:47`, `advisories/02-outside-threat-model-worth-fixing/README.md:27`, and `advisories/02-outside-threat-model-worth-fixing/41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-qfile-unpacker-qrexec-and-u2f.md:14` still list `s6-ipc-unpacker-usb-auth/` as **`21` patches** instead of **`22`**.
     4. Top-level `SECURITY.md:6` (linked at the top of `README.md`) still says **`322-file verified patch suite`** and **`Traces 26–40`**.
   - **`P3` (Same-page contradiction in staged `docs/aws-qubes-lab.md:17` right below edited line 15):** Line 15 was updated to record `Trace 42` running the `4.3.20` binary from a temporary directory, yet Line 17 immediately below it omits `QSB-127`/`QSB-128`, says *"No live test in this repository ran on those packages"*, and points `v4.3.20` readers only to **Advisory 47** (now `P4-02`-only) without mentioning [`08-MEDIUM`](../../../../advisories/01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md) or `Trace 42`.
   - **`P4` (Fresh Dec-08 upstream GitHub HEAD move after `02:28 UTC` — `qubes-desktop-linux-manager` `main` `61f1abeab4 -> 969aa382cc`):** A live `git ls-remote` across all 124 repositories at `06:06 UTC` on 8 December 2026 shows **16** repositories now differ from the 4 December manifest (`QubesOS/qubes-desktop-linux-manager` `main` merged PRs `#352`, `#353`, `#356`, `#359` to `969aa382cc`; `release4.3` `abed786495` unchanged). Fresh-clone verification (`git am --whitespace=error`) confirms `saturation/s4-dom0-wm-gui/qubes-desktop-linux-manager-main.patch` (`ab19076cb919…`) **still applies cleanly** on `969aa382cc` (tree `a9fe5bc48520bad7f6e2e7c7019106d194c10bca`); `README.md:79` should update `15 -> 16` (`02:28 UTC -> 06:06 UTC`).

Exact `oldString` -> `newString` fixes for `P1`–`P4` (and minor `M1`), pre-verified in memory against `stage-p401-draft/tree/` (`count == 1`, `0` broken/spaced links, `0` `p401_check.py` banned-phrase hits), are given in Section 5.

---

## 2. Verification of Check #1: Closure of Prior Reviews, Claim Bar & Dec-08 Freshness

### 2.1 Item-by-Item Closure Matrix

| Prior Review & IDs | Requirement | Status in `stage-p401-draft/tree/` |
|---|---|---|
| **Carbon `D1`** (`p4-gui-x11/README.md`) | Remove stale `"remains incomplete"` Fable status in `## Limits` and stale `"final release4.3 patch/binary"` labels on `51a1bcb9...` | **CLOSED:** Top update blocks + `## Limits` (`L253`–`L256`) accurately distinguish 5 Dec `51a1bcb9...` (`Trace 39`) from 8 Dec `F1`-revised `78a31354...` / `bdcc0544...` (`Trace 42`) and record completed Fable R2 + Carbon R4 code PASS and Trace 42 placement reviews (`0` `"remains incomplete"` or `"final release4.3"` matches). |
| **Carbon `D2`** (`verification/.../post-saturation/README.md`, `47-MEDIUM`) | Fix `"2-commit"` -> 4-commit `qubesdb-pass2-r43`, list all replaced `pass2-unified` files, add Fable P1/P2 reviews to §5 table, remove `"final"` on 5 Dec `qubes-guid.post-p4` | **CLOSED:** §5 (`L148`, `L149`, `L154`) lists `15` `pass2-unified` files, 4-commit `qubesdb` `main`/`r43`/`r43-v434`, all replaced files, Fable P1 (`19/19`) & P2 (`13/13`), and 5 Dec date on `51a1bcb9...` (`L103`, `L137`, `L187`). |
| **Carbon `D3`** (`05-MEDIUM`) | Remove self-contradictory `"standalone"` claims for `11319-*-main.patch` at `L3`, `L18`, `L151` | **CLOSED:** `L3`, `L18`, and `L151` all state `standalone on release4.3` and `stacked on 11317c + 11318 on main`. |
| **Carbon `D4`** (`patches/verified/README.md`) | Sync review record count and add `Traces 41–42` at `L7` & `L19` | **CLOSED:** `L7` cites `Traces 39–42` and `L19` cites `Trace 39`, `Trace 42`, `Trace 40`, `Trace 41`, and **`24 review records`** (matching the 24 `.md` files in `reviews/`). |
| **Carbon `D5`** (`advisories/WORKAROUNDS.md` §18.6) | Sync `qubes-dist-upgrade` stage-5 `>= 15000 MiB` and live first-boot journal / `Trace 41` facts | **CLOSED:** `L1135` accurately states both while preserving the `L1133` heading slug. |
| **Carbon `D6`** (`17-INFO`, `18-MEDIUM`, `02/README.md`) | Sync `qubes-core-qubesdb` PR `#86` (`ec67cc96a3` + `v4.3.4` `ec6e82998c`) and 4-commit `pass2` stack | **CLOSED:** `17-INFO:11`, `18-MEDIUM:9,12`, and `02/README.md:14` all cover `ec67cc96a3` (`main`) and `v4.3.4` `ec6e82998c` (`release4.3`) plus `v4.3.3` `aeb3c8d848`. |
| **Fable `N1`** (`QSB-127` & `QSB-128`) | Cite official `QSB-127` (clipboard injection, credits `hippalecryon` then `faycalbaklouti`) and `QSB-128` (`#11316` border bypass, credits `faycalbaklouti`), update `126 -> 128` bulletins | **CLOSED** across `README.md`, `advisories/README.md`, `01/README.md`, `02/README.md`, `02-HIGH`, `04-MEDIUM`, `08-MEDIUM`, and `WORKAROUNDS.md` (`0` remaining `"126 bulletins"` or `"QSB-001 to QSB-126"` strings; see `P3` for one missed parenthetical in `docs/aws-qubes-lab.md:17`). Verified verbatim against `qubes-secpack` `61a418d387ff`. |
| **Fable `N2`** (Dec-08 upstream branch moves) | Rebase/update broken `main`/`r43` stacks and disclose moved repos across all 124 repos | **CLOSED (with live `06:06 UTC` refresh in `P4`):** All broken stacks (`qubes-core-admin` `73933dd1f5`, `qubes-manager` `55a87fe7ae` + re-authored `r43`, `qubes-core-qubesdb` `v4.3.4` `ec6e82998c`) are rebased, dual-PASS reviewed, and promoted; kernel `6.18.66` (`4d5ced87b9`) `34/37` apply-only status is disclosed everywhere. |
| **Fable `N3` + Both `Trace 42` Placement Reviews** | Promote `P4-01` to `08-MEDIUM` in `01/`, split `47-MEDIUM` to `P4-02`-only in `02/`, enforce Fable §5.1 sentences & §5.2 / Carbon §3.4 banned phrases, publish 20 PNGs & `reproducers/trace42-gui-p401/`, fix `SUMMARY.md` (§5.3) | **CLOSED:** Verified 12/12 Fable §5.1 required sentences, `0` blocking banned phrases across 42 changed Markdown files + `trace-42-corrected-summary.md`, `7/7` verbatim `Trace 42` excerpts in `08-MEDIUM`, `20/20` PNGs, visible 6-point withdrawal in `47-MEDIUM`, and complete `reproducers/trace42-gui-p401/` package. |
| **Fable `L1`–`L11`** | 11 smaller precision fixes (`Trace 41` `23:55 UTC` 5 Dec timestamp, PR `#86` authorship, `11322-01` apply note, `afb194637fe5` count note, Fable R5 text-only note, `0017` message note, `F1`+`F2`–`F8`, `Trace 41` cold-start limit, `firewall.py` hunk-left-out phrasing, `QSB-104` wording, `da440b65e2` `"contains"`) | **CLOSED (`L1`–`L10` `100%`; `L11` fixed in `README.md` & `advisories/README.md`, with 1 minor remnant in `post-saturation/README.md:25` noted in `M1`).** |

### 2.2 Live 124-Repository Upstream HEAD Check (`2026-12-08 06:06 UTC`)

Running `git ls-remote` across all 124 repositories of `verification/maintainer-triage/upstream-refs-2026-12-04-124repos.json` plus `release4.3` branches and `qubes-secpack` confirmed:
- `qubes-secpack` `main` remains `61a418d387ffddf9e6b13a535789aab9f53b96ba` (newest bulletin: `qsb-128-2026.txt`).
- All documented rebased targets remain at the exact commits tested by Fable and Carbon: `qubes-gui-daemon` (`main` `4d8c2519ec`, `release4.3` = `v4.3.20` `0542143e1b`), `qubes-core-admin` (`main` `73933dd1f5`, `release4.3` `16d5a73334`), `qubes-core-admin-linux` (`main` `a2ff2c3b28`, `release4.3` `261db2ec53`), `qubes-core-qubesdb` (`main` = `release4.3` = `v4.3.4` `ec6e82998c`), `qubes-manager` (`main` `55a87fe7ae`, `release4.3` `15f8d8e193`), and `qubes-linux-kernel` (`stable-6.18` `4d5ced87b9`, `main` `44b9a3c532`).
- **One repository moved after the `02:28 UTC` check:** `QubesOS/qubes-desktop-linux-manager` `main` moved from `61f1abeab4` to `969aa382cc` (`Merge remote-tracking branch origin/pr/359`, plus PRs `#352`, `#353`, `#356`; `release4.3` `abed786495` unchanged), bringing the count of repositories differing from the 4 December manifest from `15` to **`16`**. On a fresh clone of `969aa382cc`, staged `patches/verified/saturation/s4-dom0-wm-gui/qubes-desktop-linux-manager-main.patch` (`ab19076cb919…`) **applies cleanly with `git am --whitespace=error`** (`tree a9fe5bc48520bad7f6e2e7c7019106d194c10bca`). See `P4` below.

---

## 3. Verification of Check #2: Patches, Manifests, Traces, Reproducers & Review Ledgers

| Artifact Set | Count | Verification Performed | Result |
|---|---:|---|---|
| `patches/verified/**/SHA256SUMS.txt` | `20` manifests / `324` `.patch` files | Bidirectional `sha256sum` check (`core-python` `25`, `userspace-c` `25`, `linux-kernel` `14`, `xen-qemu` `18`, `frontiers` `20`, `saturation` `132` [`s1` `20`, `s2` `8`, `s3` `20`, `s4` `22`, `s5` `27`, `s6` `22`, `s7` `6`, `s8` `7`], `post-saturation` `90` [`p1` `18`, `p2` `13`, `p3` `18`, `p4` `6`, `p5` `14`, `p6` `6`, `pass2-unified` `15`]) | **`PASS` (`324/324` `1:1`)** |
| Staged `.patch` promotions | `48` files (`89` commits) | Byte-for-byte SHA-256 comparison against dual-PASS sources: `p4-fable-fix/out/` (`6`), `fix-p3-fable/out/` (`18`), `fix-p7-fable/out/` (`8`), `fix-r3-lint-and-p3/out/` (`8`), `rebase-dec08/out/` (`4`), `rebase-qubes-manager/out/` (`4`); LF line endings (`0` CRLF); `Co-authored-by: sisyphus-dev-ai` on `88/88` project commits (`0016` is pure upstream Peter Maydell `f996ee991c`); `faycalbaklouti` author on `4/4` `qubes-manager` files | **`PASS` (`48/48`)** |
| `traces/41-*` & `traces/42-*` + `traces/42-shots/*` | `4` trace files + `20` PNGs + `1` manifest | Byte-for-byte comparison against `live-qsb-traces/` (`34ce07f1…`, `decbcfe2…`, `2ed6cfb2…`, `c7f145be…`) and `live-trace-42/shots/` (`169e36e0…`); PNG header/chunk inspection (`0` `tEXt`/`zTXt`/`iTXt` metadata leaks); line-by-line match of all `7` ` ```text ` blocks in `08-MEDIUM` against `traces/42-*.txt` | **`PASS` (`25/25`)** |
| `reproducers/trace42-gui-p401/*` | `4` files | Byte-for-byte match of `t42_guest_icccm.c` (`e0656089…`), `t42_dom0_measure.py` (`ed25fd07…`), and `run_trace_42.sh` (`a59675aa…`) against `live-trace-42/`; full line-by-line read confirming `0` IPs/hostnames/secrets/machine-IDs and exact match with `README.md` compile/run/cleanup steps | **`PASS` (`4/4`)** |
| `verification/verified-patches/post-saturation/reviews/*` | `11` added + `1` edited (`24` total) | `difflib` hunk-by-hunk comparison of all 11 newly added review files against raw `review.md` files + raw SHA-256 header verification (`be862b5f…`, `5ed69da3…`, `d9a7968c…`, `4b9244da…`, `f158e10f…`, `05da4b5f…`, `9301d8c5…`, `31a65403…`, `c32f4b76…`, `660bbb35…`, `9f4103a0…`) | **`PASS` (`11/11`, redactions only)** |

---

## 4. Verification of Check #3: Repository Gates & Hygiene

All gates were re-executed read-only (`GIT_OPTIONAL_LOCKS=0 PYTHONDONTWRITEBYTECODE=1`, `pytest -p no:cacheprovider`) directly against `stage-p401-draft/tree/`:

| Gate / Scan | Result |
|---|---|
| `verification/maintainer-triage/check_index.py` | **`PASS`** (`18` linked issues incl. log-only `#9084`, `3,713` local review links present, GUI fix coverage truthful) |
| `pytest verification/maintainer-triage/test_index.py` | **`PASS`** (`10 passed`) |
| `verification/maintainer-triage/secret_scan.py` | **`PASS`** (`146` staged/outgoing paths scanned; `0` credential or VM machine-ID matches) |
| `stage-p401-draft/_tools/p401_check.py` | **`PASS`** (`12/12` required sentences, `0` blocking banned phrases, `7` audited non-`P4-01` allowed hits, `0` new public IPs/IDs, `0` out-of-set `qubes-issues` URLs, `0` frozen-artifact changes) |
| `stage-final-docs/_tools/anchor_check.py` + independent full-tree link/slug audit | **`PASS` on resolved links & `#anchors`** (`98/98` anchors valid, `0` missing relative targets across all `.md` files), **except `2` malformed `[text] (url)` spaced links in `patches/verified/README.md:21` (`P1` below)** |
| Whole-repo & 146-path IP / AWS-ID / secret / frozen-path scan | **`PASS`** (`0` occurrences of lab public IPs `<aws-lab-host>` / `<aws-lab-host>` or `i-0*` / `vpc-*` / `subnet-*` / `sg-*` / `vol-*` / `ami-*` / `AKIA*` anywhere in tracked files; `0` changes to Traces `01`–`40`, `candidates/`, `withdrawn/`, non-README `third-pass/`/`fourth-pass/`, or retracted folder-`01` advisories) |

---

## 5. Required Documentation Fixes Before Push (`P1`–`P4`, plus optional `M1`)

Every `oldString` below was tested against `stage-p401-draft/tree/` (`count == 1`), introduces `0` broken or spaced links, and triggers `0` `p401_check.py` banned-phrase hits. *(Note: `SECURITY.md` is currently unstaged at `HEAD`, so editing it adds 1 path -> `147` staged paths.)*

### `P1` — Fix two broken `[text] (url)` spaced Markdown links in `patches/verified/README.md` (Line 21)

- **File:** `patches/verified/README.md` (line 21)
- **`oldString`:**
```markdown
re-authored together with [`frontiers/qubes-manager-r43.patch`] (frontiers/qubes-manager-r43.patch) and [`saturation/s4-dom0-wm-gui/qubes-manager-r43.patch`] (saturation/s4-dom0-wm-gui/qubes-manager-r43.patch) on `release4.3` `15f8d8e193`;
```
- **`newString`:**
```markdown
re-authored together with [`frontiers/qubes-manager-r43.patch`](frontiers/qubes-manager-r43.patch) and [`saturation/s4-dom0-wm-gui/qubes-manager-r43.patch`](saturation/s4-dom0-wm-gui/qubes-manager-r43.patch) on `release4.3` `15f8d8e193`;
```

---

### `P2` — Sync remaining `14 -> 15` (`pass2-unified`), `131 -> 132` (`saturation`), `21 -> 22` (`s6`), `322 -> 324` (`SECURITY.md`), and `Traces 26–42` counts

1. **`patches/verified/post-saturation/README.md` (Line 13):**
   - **`oldString`:**
```markdown
| [`pass2-unified/`](pass2-unified/README.md) | Non-overlapping Pass-2 series (`core-admin`, `core-agent-linux`, `admin-linux`, `addon-whonix`, `libvirt`, `salt-dom0-update`, `gpg-sign`, `qubesdb`) | 14 | [Post-saturation ledger](../../../verification/verified-patches/post-saturation/README.md) |
```
   - **`newString`:**
```markdown
| [`pass2-unified/`](pass2-unified/README.md) | Non-overlapping Pass-2 series (`core-admin`, `core-agent-linux`, `admin-linux`, `addon-whonix`, `libvirt`, `salt-dom0-update`, `gpg-sign`, `qubesdb`) | 15 | [Post-saturation ledger](../../../verification/verified-patches/post-saturation/README.md) |
```

2. **`patches/README.md` (Lines 9–10 and Line 14):**
   - **Lines 9–10 `oldString`:**
```markdown
| **[`verified/README.md`](verified/README.md)** | **Master index of all 324 verified (`82` replacement + `20` frontier + `132` full-saturation + `90` post-saturation & unified Pass-2), `-Werror`-compiled, sanitizer-tested, and adversarially verified patches** (`core-python`, `userspace-c`, `linux-kernel`, `xen-qemu`, `frontiers`, `saturation`, `post-saturation`) plus live Qubes OS 4.3.2 & nested-Xen post-fix traces ([Traces 26–40](../traces/README.md)). |
| **[`verified/post-saturation/README.md`](verified/post-saturation/README.md)** | **90 newly verified & cross-family-reviewed post-saturation & unified Pass-2 patch files** across Xen `4.19.6-7` (`p1-xen-419`, `18`), Linux `6.18.65` (`p2-linux-618`, `13`), QEMU `9.0.2` stubdomains (`p3-qemu-902`, `18`), `qubes-gui-daemon` `v4.3.18` & `v4.3.20` (`p4-gui-x11`, `6`), IPC/unpacker/U2F/proxies (`p5-ipc-userspace`, `14`), `qubesd`/NetVM/Whonix (`p6-qubesd-net-whonix`, `6`), and unified Pass-2 (`pass2-unified`, `15`; [Traces 39](../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt)–[40](../traces/40-nested-xen-419-hvm-mmio-straddle-vioapic-pre-and-post.txt), [ledger & reviews](../verification/verified-patches/post-saturation/README.md)). |
```
   - **Lines 9–10 `newString`:**
```markdown
| **[`verified/README.md`](verified/README.md)** | **Master index of all 324 verified (`82` replacement + `20` frontier + `132` full-saturation + `90` post-saturation & unified Pass-2), `-Werror`-compiled, sanitizer-tested, and adversarially verified patches** (`core-python`, `userspace-c`, `linux-kernel`, `xen-qemu`, `frontiers`, `saturation`, `post-saturation`) plus live Qubes OS 4.3.2 & nested-Xen post-fix traces ([Traces 26–42](../traces/README.md)). |
| **[`verified/post-saturation/README.md`](verified/post-saturation/README.md)** | **90 newly verified & cross-family-reviewed post-saturation & unified Pass-2 patch files** across Xen `4.19.6-7` (`p1-xen-419`, `18`), Linux `6.18.65` (`p2-linux-618`, `13`), QEMU `9.0.2` stubdomains (`p3-qemu-902`, `18`), `qubes-gui-daemon` `v4.3.18` & `v4.3.20` (`p4-gui-x11`, `6`), IPC/unpacker/U2F/proxies (`p5-ipc-userspace`, `14`), `qubesd`/NetVM/Whonix (`p6-qubesd-net-whonix`, `6`), and unified Pass-2 (`pass2-unified`, `15`; [Traces 39](../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt)–[42](../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt), [ledger & reviews](../verification/verified-patches/post-saturation/README.md)). |
```
   - **Line 14 `oldString`:**
```markdown
| **[`verified/saturation/README.md`](verified/saturation/README.md)** | **131 newly verified & adversarially reviewed patch files across the 124-repository Qubes OS R4.3 + Whonix/Kicksecure full-saturation audit**
```
   - **Line 14 `newString`:**
```markdown
| **[`verified/saturation/README.md`](verified/saturation/README.md)** | **132 newly verified & adversarially reviewed patch files across the 124-repository Qubes OS R4.3 + Whonix/Kicksecure full-saturation audit**
```

3. **`README.md` (Line 47), `advisories/02-outside-threat-model-worth-fixing/README.md` (Line 27), and `advisories/02-outside-threat-model-worth-fixing/41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-qfile-unpacker-qrexec-and-u2f.md` (Line 14) (`s6` `21 -> 22`):**
   - **`README.md` Line 47:**
     - `oldString`: <code>&#91;&#96;saturation/s6-ipc-unpacker-usb-auth/&#96;&#93;(patches/verified/saturation/s6-ipc-unpacker-usb-auth/) (&#96;21&#96; patches)</code>
     - `newString`: <code>&#91;&#96;saturation/s6-ipc-unpacker-usb-auth/&#96;&#93;(patches/verified/saturation/s6-ipc-unpacker-usb-auth/) (&#96;22&#96; patches)</code>
   - **`advisories/02-outside-threat-model-worth-fixing/README.md` Line 27:**
     - `oldString`: <code>&#91;&#96;s6-ipc-unpacker-usb-auth/&#96; (&#96;21&#96; patches)&#93;(../../patches/verified/saturation/s6-ipc-unpacker-usb-auth/).</code>
     - `newString`: <code>&#91;&#96;s6-ipc-unpacker-usb-auth/&#96; (&#96;22&#96; patches)&#93;(../../patches/verified/saturation/s6-ipc-unpacker-usb-auth/).</code>
   - **`advisories/02-outside-threat-model-worth-fixing/41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-qfile-unpacker-qrexec-and-u2f.md` Line 14:**
     - `oldString`:
```markdown
| **Verified patches** | [`patches/verified/saturation/s6-ipc-unpacker-usb-auth/`](../../patches/verified/saturation/s6-ipc-unpacker-usb-auth/) (`21` patch files; note `usb-proxy-main`, `split-gpg`, and `split-gpg2` stack on top of [`patches/`](../../patches/README.md) second-pass patches) |
```
     - `newString`:
```markdown
| **Verified patches** | [`patches/verified/saturation/s6-ipc-unpacker-usb-auth/`](../../patches/verified/saturation/s6-ipc-unpacker-usb-auth/) (`22` patch files, including `qubes-core-qubesdb-r43-v434.patch` added on 8 December 2026; note `usb-proxy-main`, `split-gpg`, and `split-gpg2` stack on top of [`patches/`](../../patches/README.md) second-pass patches) |
```

4. **`SECURITY.md` (Line 6) and trace-range sync in `patches/WITHDRAWN.md` (Line 3), `patches/third-pass/README.md` (Line 3), `patches/fourth-pass/README.md` (Line 3):**
   - **`SECURITY.md` Line 6:**
     - `oldString`: <code>&#42;&#42;&#91;322-file verified patch suite (&#96;patches/verified/&#96;)&#93;(patches/verified/README.md)&#42;&#42; (backed by &#96;-Werror&#96; builds, sanitizer/&#96;qtest&#96;/container suites, and live Qubes OS 4.3.2 post-fix &#91;Traces 26–40&#93;(traces/README.md), of which Trace 40 ran in an isolated nested-Xen test machine rather than in Qubes)</code>
     - `newString`: <code>&#42;&#42;&#91;324-file verified patch suite (&#96;patches/verified/&#96;)&#93;(patches/verified/README.md)&#42;&#42; (backed by &#96;-Werror&#96; builds, sanitizer/&#96;qtest&#96;/container suites, and live Qubes OS 4.3.2 post-fix &#91;Traces 26–42&#93;(traces/README.md), of which Trace 40 ran in an isolated nested-Xen test machine rather than in Qubes)</code>
   - **`patches/WITHDRAWN.md` Line 3:** `Traces 26–40` -> `Traces 26–42` (<code>plus &#91;live &amp; nested-Xen post-fix Traces 26–40&#93;(../traces/README.md)).</code> -> <code>plus &#91;live &amp; nested-Xen post-fix Traces 26–42&#93;(../traces/README.md)).</code>)
   - **`patches/third-pass/README.md` Line 3:** `Traces 26–40` -> `Traces 26–42` (<code>plus &#91;live &amp; nested-Xen post-fix Traces 26–40&#93;(../../traces/README.md);</code> -> <code>plus &#91;live &amp; nested-Xen post-fix Traces 26–42&#93;(../../traces/README.md);</code>)
   - **`patches/fourth-pass/README.md` Line 3:** `Traces 26–40` -> `Traces 26–42` (<code>plus &#91;live &amp; nested-Xen post-fix Traces 26–40&#93;(../../traces/README.md);</code> -> <code>plus &#91;live &amp; nested-Xen post-fix Traces 26–42&#93;(../../traces/README.md);</code>)

---

### `P3` — Reconcile `docs/aws-qubes-lab.md` Line 17 with edited Line 15 (`Trace 42`, `08-MEDIUM`, and `QSB-127`/`QSB-128`)

- **File:** `docs/aws-qubes-lab.md` (line 17)
- **`oldString`:**
```markdown
> **No longer the newest `security-testing` level:** R4.3 `security-testing` has since published `xen-hypervisor-4.19.6-7.fc41` ([QSB-126](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt), XSA-543; repository index 4 December 2026 04:47) and `qubes-gui-daemon-4.3.20-1.fc41` / `qubes-gui-dom0-4.3.20-1.fc41` (5 December 2026 15:00), and this lab has not installed them. No live test in this repository ran on those packages (the source-level `v4.3.20` `Xvfb` checks and the Xen builds on `v4.19.6-7` are described in Advisories 47 and 45), and the template package versions below were not re-checked for this note.
```
- **`newString`:**
```markdown
> **No longer the newest `security-testing` level:** R4.3 `security-testing` has since published `xen-hypervisor-4.19.6-7.fc41` ([QSB-126](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt), XSA-543; repository index 4 December 2026 04:47) and `qubes-gui-daemon-4.3.20-1.fc41` / `qubes-gui-dom0-4.3.20-1.fc41` (5 December 2026 15:00; [QSB-127](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-127-2026.txt), [QSB-128](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt)), and this lab has not installed them. No live test in this repository ran with those packages installed, except that [Trace 42](../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt) ran the `qubes-guid` binary from the signed `qubes-gui-daemon-4.3.20-1.fc41` RPM in a temporary directory next to the installed 4.3.18 (`08-MEDIUM`, [report](../advisories/01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md); the source-level `v4.3.20` `Xvfb` checks and the Xen builds on `v4.19.6-7` are described in Advisories [47](../advisories/02-outside-threat-model-worth-fixing/47-MEDIUM-gui-daemon-icccm-titlebar-hide-race-and-workarea-crash.md) and [45](../advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md)), and the template package versions below were not re-checked for this note.
```

---

### `P4` — Update `README.md` Line 79 for the `06:06 UTC` `qubes-desktop-linux-manager` `main` move (`15 -> 16` moved repositories; `git am --whitespace=error` verified clean on `969aa382cc`)

- **File:** `README.md` (line 79, two adjacent phrases in the Dec-08 re-check sentence)
  1. `oldString`:
```markdown
**Re-check, 8 December 2026 (`git ls-remote` of all 124 repositories at 01:41 UTC in the final-docs review, repeated at 02:28 UTC):** 15 repositories now differ from the 4 December manifest.
```
     `newString`:
```markdown
**Re-check, 8 December 2026 (`git ls-remote` of all 124 repositories at 01:41 UTC in the final-docs review, repeated at 02:28 UTC and 06:06 UTC):** 16 repositories now differ from the 4 December manifest.
```
  2. `oldString`:
```markdown
and `qubes-app-linux-split-gpg`, `qubes-app-linux-split-gpg2`, `qubes-core-admin-client`, `qubes-core-qrexec`, `qubes-linux-utils`, `qubes-desktop-linux-i3-settings-qubes`, `qubes-gui-agent-windows`, `qubes-vmm-xen-windows-pvdrivers`, `qubes-linux-kernel` and `qubes-anaconda` moved. The published files for the first seven of these still apply with `git am --whitespace=error`
```
     `newString`:
```markdown
and `qubes-app-linux-split-gpg`, `qubes-app-linux-split-gpg2`, `qubes-core-admin-client`, `qubes-core-qrexec`, `qubes-linux-utils`, `qubes-desktop-linux-i3-settings-qubes`, `qubes-desktop-linux-manager` (`969aa382cc`), `qubes-gui-agent-windows`, `qubes-vmm-xen-windows-pvdrivers`, `qubes-linux-kernel` and `qubes-anaconda` moved. The published files for the first eight of these still apply with `git am --whitespace=error`
```

---

### `M1` (Optional non-blocking `L11` remnant) — `verification/verified-patches/post-saturation/README.md` (Line 25)

- **`oldString`:** `` `qubes-core-admin` `main` (`da440b65e2`) merged pull requests `#992` and `#979` ``
- **`newString`:** `` `qubes-core-admin` `main` (`da440b65e2`) contains pull requests `#992` and `#979` ``

---

## 6. Final Verdict

**`NEEDS-CHANGE`** — apply the small Markdown-only fixes `P1`–`P4` (and optional `M1`) above, re-run `check_index.py`, `pytest -p no:cacheprovider test_index.py`, `secret_scan.py`, `anchor_check.py`, and `p401_check.py`, and the staged repository update is ready to commit and push.

---

## Round-2 Final Pre-Push Confirmation: PASS

| | |
|---|---|
| **Reviewer** | `gemini/gemini-4-carbon` (`ai-gateway`, read-only Round-2 pre-push confirmation) |
| **Date** | 2026-12-08 (`07:22`–`07:30` UTC) |
| **Target Evaluated** | Rebuilt `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/stage-p401-draft/tree/` (`149 files changed, 13358 insertions(+), 1277 deletions(-)` staged against `2bc39bd2ed7210bfaf0e7a901896f2181679fee0`; `45 A` + `104 M`, `0` unstaged, `0` untracked) |
| **Provenance Note** | Everything above this addendum (lines `1`–`214`, `30,630` bytes, SHA-256 `d35bb7c0366b465d2f4ab5b2cf0f34c55deacbf03fe01dcce2eb6fa5cd29612f`) is preserved byte-for-byte unchanged and matches the source hash recorded in staged `verification/verified-patches/post-saturation/reviews/gemini-4-carbon-prepush-final-review.md` (`145b8209…`). All Git reads in `tree/` and `/srv/qubes-lab/tracker/` ran with `--no-optional-locks` (`GIT_OPTIONAL_LOCKS=0`); `.git` mtimes are untouched. |

### 1. Closure Verification (`P1`–`P4`, `M1`, Fable `R1`–`R4` & `S1`–`S7`, and `26` Sanitized Review Ledgers)

1. **`P1` / Fable `R2` (`patches/verified/README.md:19,21`):** **RESOLVED.** Both `[text] (url)` spaces on the `qubes-manager-r43.patch` links are removed (`0` CommonMark `[text] (url)` spaced links remain outside inline code spans across all `288` `.md` files in `tree/`), and line 19 reflects **`26 review records`**.
2. **`P2` / Fable `R3` & `S5` (Patch & trace-range count parity across all staged/top-level pages):** **RESOLVED.**
   - `patches/verified/post-saturation/README.md:13`: `pass2-unified/` updated `14 -> 15` (directory table sums to `90`).
   - `patches/README.md:9-10,14`: `131 -> 132` saturation patch files and `Traces 26–42` / `Traces 39–42`.
   - `README.md:47`, `advisories/02-outside-threat-model-worth-fixing/README.md:27`, and `41-MEDIUM-OPTIN-…md:14`: `s6-ipc-unpacker-usb-auth/` updated `21 -> 22`.
   - `SECURITY.md:6` (newly staged) and `patches/{WITHDRAWN.md,third-pass/README.md,fourth-pass/README.md}:3`: `324-file verified patch suite` and `Traces 26–42`.
3. **`P3` (`docs/aws-qubes-lab.md:17`):** **RESOLVED.** Line 17 now cites `QSB-127` and `QSB-128` for `qubes-gui-daemon-4.3.20-1.fc41` and explicitly notes `Trace 42`'s temporary-directory execution of the signed `4.3.20` binary (`08-MEDIUM`) alongside Advisories `47` and `45`.
4. **`P4` + Fable `S3` (`README.md:79`):** **RESOLVED.** Records the `06:06 UTC` 124-repo `git ls-remote` count of **`16` moved repositories** (adding `qubes-desktop-linux-manager` `main` `969aa382cc`, where `s4/qubes-desktop-linux-manager-main.patch` applies cleanly with `git am --whitespace=error`), and clarifies `"All of these \"still apply\" results are apply-only checks: apart from the rebased files named above (container builds and tests), nothing was built or tested on the new heads."`
5. **Fable `R1`, `R4`, `S1`, `S2`, `S4`, `S6`, `S7` & Carbon `M1`:** **ALL RESOLVED & INDEPENDENTLY VERIFIED.**
   - **`R1` (`08-MEDIUM:82`):** Independently decoded all 20 PNGs (`traces/42-shots/*.png`) and confirmed `xfce4-notifyd` boxes appear in the exact **7** screenshots named (all 4 of run 2 + normal/B/C of run 3) and overlap only `run2-post-v4318-t0-D-fullscreen.png` without altering any border/title-band pixel count.
   - **`R4` & `M1` (`verification/verified-patches/post-saturation/README.md:26,138`):** Line 138 accurately describes `Trace 39` as running against `qubes-guid.pre-p4` (`v4.3.18` + earlier lab patches incl. `h03`, not the stock package), and line 26 uses `"contains pull requests #992 and #979"`.
   - **`S1`, `S2`, `S4`, `S6`, `S7`:** Verified `47-MEDIUM:29` (`December 2020` `_NET_WORKAREA` history), `08-MEDIUM:16,255,257` & `WORKAROUNDS.md:15` (`qvm-start-daemon` vs untested full qube restart), `README.md:27` & `18-MEDIUM:9` (re-verified via HTTPS against `yum.qubes-os.org`: `qubes-db-4.3.4-1.fc41.x86_64.rpm` returns HTTP `200` in `current-testing` and `404` in `current` and `security-testing`), `08-MEDIUM:5,289` + `p4-gui-x11/README.md:3` + ledger `:32,99` (`"voted to move"` and `p4-gui-x11/` filename disambiguation), and `pass2-unified/README.md:3` + ledger `:145` (Rounds 4–9 attribution for 6–8 Dec replacements).
6. **Two Newly Staged Sanitized Review Ledgers (`26` total in `verification/verified-patches/post-saturation/reviews/`):** **VERIFIED.**
   - `fable-5-2-prepush-final-review.md` (`d636a5b4…`) cites exact raw SHA-256 `7d1bb89150791a3d…` (`verify-fable-prepush/review.md`) and `gemini-4-carbon-prepush-final-review.md` (`145b8209…`) cites exact raw Round-1 SHA-256 `d35bb7c0366b465d…` (`verify-carbon-prepush/review.md` lines `1`–`214`); hunk-by-hunk `difflib` inspection confirms only `<aws-lab-host>` redactions and unpublished relative-link plain-text conversions (`0` altered verdicts, `0` raw public IPs or cloud IDs). Both are indexed in `verification/verified-patches/post-saturation/README.md` (Section 0 + archived review list).

### 2. Final Re-Run of Integrity & Hygiene Gates (`0` Failures)

- `20/20` patch `SHA256SUMS.txt` manifests (`324/324` `.patch` files) & `48/48` staged patch promotions: **`PASS`**
- `traces/42-shots/SHA256SUMS.txt` (`20/20` PNGs), `traces/{41,42}-*.{txt,cast}`, `reproducers/trace42-gui-p401/*`: **`PASS`**
- `check_index.py`: **`PASS`** (`18` linked issues, `3,727` local review links present, GUI fix coverage truthful)
- `pytest -p no:cacheprovider verification/maintainer-triage/test_index.py`: **`PASS`** (`10 passed`)
- `secret_scan.py`: **`PASS`** (`149` staged/outgoing paths scanned; `0` matches)
- `anchor_check.py` + independent full-tree link/spaced-link/slug scan (`288` `.md` files): **`PASS`** (`98` anchors, `0` missing, `0` broken links, `0` spaced links)
- `_tools/p401_check.py` + whole-repo IP/cloud-ID/issue-URL/whitespace check: **`PASS`** (`12/12` required sentences, `0` blocking banned phrases, `0` raw lab IPs/cloud IDs, `0` out-of-set `qubes-issues` URLs, `0` frozen-artifact changes, `0` non-patch whitespace errors)

### Final Round-2 Verdict: **`PASS`** (ready to commit and push to GitHub)
