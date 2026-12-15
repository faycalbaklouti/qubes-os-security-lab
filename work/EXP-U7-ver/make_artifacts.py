#!/usr/bin/env python3
import json
import os

TRK_PROOF = "/srv/qubes-lab/tracker/proofs/QubesOS__qubes-core-admin__features-request-limit"
LANE = "/srv/qubes-lab/runs/completion-20261212/EXP-U7-ver"
KIT = os.path.join(LANE, "kits/f01")
JQ = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items"
SHA = "ad8449b9b08116d13cde1e12920967a89034e66d"
PROOF_URL = f"https://github.com/faycalbaklouti/qubes-os-security-lab/blob/{SHA}/proofs/QubesOS__qubes-core-admin__features-request-limit/README.md"

part_b = open(os.path.join(TRK_PROOF, "part-b-u7-01.log")).read().strip()
part_b_tail = open(os.path.join(TRK_PROOF, "part-b-tail.log")).read().strip()
part_a = open(os.path.join(TRK_PROOF, "part-a-u7-02.log")).read().strip()
bm_cross = open(os.path.join(TRK_PROOF, "bm-cross-20000.log")).read().strip()
bm_swap = open(os.path.join(TRK_PROOF, "bm-swap-run.log")).read().strip()
unit_ci = open(os.path.join(TRK_PROOF, "unit-ci.log")).read().strip()

# Split part_b into logical before / after+regression sections so each fold is easy to scan
idx_after = part_b.index("=== ROUND: AFTER-MAIN-FIX-84dc557e")
before_rpm_trace = part_b[:idx_after].rstrip()
after_rpm_trace = part_b[idx_after:].rstrip() + "\n\n" + part_b_tail

# Extract template counts section from part_a
part_a_lines = []
for line in part_a.splitlines():
    if line.startswith("--- 2. Fedora"):
        break
    part_a_lines.append(line)
tpl_counts_trace = "\n".join(part_a_lines).strip()

pr_md = f"""Title: api: limit the number of entries in qubes.FeaturesRequest [bug:low]

Any running qube can stall `qubesd` for tens of seconds and bloat `qubes.xml` by writing thousands of `/features-request/` entries into its own QubesDB and calling `qubes.FeaturesRequest` (allowed for `@anyvm` by default policy). Reject requests with more than `MAX_FEATURES_REQUEST` (`1024`) entries before reading their values.

`qubes_features_request()` reads each key under `/features-request/` synchronously inside the `qubesd` event loop, and `SupportedFeaturesExtension.supported_rpc()` stores every `supported-rpc.*=1` entry on the calling qube (including AppVMs and disposables). Standard templates advertise 70 to 83 entries (`debian-13-xfce`: 70, `fedora-44-xfce`: 74, `whonix-gateway-18`: 79, `whonix-workstation-18`: 83; Windows QWT uses `qubes.NotifyTools` with 5 fixed keys), so 1024 leaves over 12x headroom. Individual key lengths (`< 64` bytes) and value lengths (`< 3072` bytes) are already bounded by `qubesdb-daemon`, and `supported_rpc()` replaces prior `supported-rpc.*` entries rather than accumulating across calls.

Tested end to end on Qubes OS 4.3.2 (`dom0` kernel `6.18.66-2.qubes.fc41`, Xen `4.19.6`, `qubes-db-dom0-4.3.3-1.fc41`, KSM off in `dom0`) by building Fedora 41 RPMs of `main` base (`d6f47cb4`) and this commit (`84dc557e`), plus a supporting bare-metal Qubes OS 4.3.2 run (`qubes-core-dom0-4.3.53-1.fc41`, KSM off). Full logs and patch: [proof README]({PROOF_URL}).

| Run | Input from unprivileged AppVM | `qubes.FeaturesRequest` | Concurrent `qubesd` / cross-qube wait | Stored `supported-rpc.*` / `qubes.xml` |
|---|---|---|---|---|
| Built `main` base RPM (`4.4.1-1.u7vbase`, nested lab) | 20,000 entries | `rc=0` in `24.31 s` | `dom0` `admin.vm.List` max `24,251 ms` (median `180 ms`); second-qube qrexec timed out at `120,090 ms` | `20,000` stored; `69 KB -> 1.38 MB` |
| Built PR RPM (`4.4.1-1.u7v84dc557e`, nested lab) | 20,000 entries | `rc=2` in `0.34 s` | `dom0` `admin.vm.List` max `434 ms` (median `229 ms`, 40/40 `rc=0`)* | `0` stored; `69 KB` (unchanged) |
| Boundary & CLI regression (`4.4.1-1.u7v84dc557e`) | `1025` / `1024` / `qvm-features-request --commit` (85 entries, 3 `supported-rpc.*`) | `1025`: `rc=2` (`0.39 s`); `1024`: `rc=0` (`1.48 s`); `85`: `rc=0` | normal | `1025`: `0`; `1024`: `1024`; `85`: 3 `supported-rpc.*` stored |
| Bare-metal 4.3.2 (`4.3.53-1.fc41`, KSM off) | 60,000 entries (before -> after) | `24.60 s` (`rc=0`) -> `0.34 s` (`rc=1`) | second-qube `GetRandomizedTime` max `24,150 ms` (median `22 ms`) -> max `61 ms` (median `26 ms`) | `60,000` stored (`3.50 MB`) -> `0` added |

*Note on the nested-lab `AFTER` run: during the preceding unpatched `main` base run, the secondary `sys-net` `qvm-run` probe timed out at `120,090 ms` (`rc=1`), leaving its `qvm-run` wrapper wedged during the `AFTER` round (where `dom0` `admin.vm.List` completed 40/40 samples at max `434 ms`); on bare metal the secondary qube probe completed 75/75 samples during the refused flood at max `61 ms`.

Unit and lint checks in Fedora 43 (`Python 3.14.10`): `test_004_features_request_too_many` fails on unpatched `main` and all 23 tests in `qubes/tests/api_misc.py` pass with this commit (`pylint 4.2.0` `10.00/10`, `black --check -l 80`, `mypy`). Affects `release4.3` as well (`enforce()` there omits `reason=`). Not tested on Qubes 4.2 or during a live `TemplateVM` package upgrade.

<details><summary>Before: stock 4.3.53 & built main base (d6f47cb4) RPMs on Qubes OS 4.3.2</summary>

```text
{before_rpm_trace}
```

</details>

<details><summary>After, boundary (1024/1025), CLI regression (85 entries) & restore: built PR RPM (84dc557e)</summary>

```text
{after_rpm_trace}
```

</details>

<details><summary>Supporting bare-metal Qubes OS 4.3.2 cross-qube latency (before & after) and template feature counts</summary>

```text
{tpl_counts_trace}

{bm_cross}

{bm_swap}
```

</details>

<details><summary>Unit tests (failing before, 23 passed after) and pylint / black / mypy</summary>

```text
{unit_ci}
```

</details>

Written with AI assistance.
"""

open(os.path.join(KIT, "pr.md"), "w").write(pr_md)

verdict_01 = f"""# EXP-U7-01 Cross-Provider Verification & Maintainer-View Review (Gemini 4 Carbon)

## Verdict: CONFIRMED & READY FOR PR (`[bug:low]`)

- **Upstream freshness & duplicate check:** Confirmed unfixed on `QubesOS/qubes-core-admin` `main` (`d6f47cb426bfe65aff8cc444d37cde7e147d5c3d`) and `release4.3` (`a6704af8` / `4.3.53-1.fc41`). Searched all open/closed issues and PRs in `QubesOS/qubes-issues` and `QubesOS/qubes-core-admin`; no duplicate exists. Complements `EXP-U5-ver` (`qubes/api/admin.py` filtering `features-request` on `admin.Events`, zero conflict in `git merge-tree`). Clean `git merge-tree` against all `main`-targeting open PRs (`#997`, `#999`, `#1000`, `#1004`, `#1006`, `#1007`, `#1010`, `#1011`, `#1012`, `#1014`, `#1015`, `#1016`, `#1017`, `#1019`, `#1020`).
- **Maintainer-view review of `MAX_FEATURES_REQUEST = 1024` & completeness check:**
  - Live template feature counts on Qubes OS 4.3.2 (`part-a-u7-02.log`): `debian-13-xfce` = 88 total (70 requested, 42 `supported-rpc.*`), `fedora-44-xfce` = 92 total (74 requested, 45 `supported-rpc.*`), `whonix-gateway-18` = 96 total (79 requested, 45 `supported-rpc.*`), `whonix-workstation-18` = 98 total (83 requested, 47 `supported-rpc.*`). Windows QWT (`advertise-tools.c:150`) uses `qubes.NotifyTools` (5 fixed keys), not `qubes.FeaturesRequest`. `1024` gives >12x safety margin.
  - Line-by-line review of `qubes/api/misc.py`, `qubes/ext/core_features.py`, `qubes/ext/services.py`, `qubes/ext/supported_features.py`, `qubes/ext/windows.py`, and `qubes-core-qubesdb/daemon/db-cmds.c`:
    - `qubesdb-daemon` already enforces `path_len < QDB_MAX_PATH` (`64` bytes -> feature key `<= 45` bytes) and `data_len < QDB_MAX_DATA` (`3072` bytes -> value `<= 3071` ASCII bytes).
    - For template-based VMs (`AppVM`, `DispVM`), `CoreFeatures`, `ServicesExtension.supported_services`, `SupportedFeaturesExtension.supported_features`, `WindowsFeatures`, `QubesWhonixExtension`, and `QubesKicksecureExtension` all return early without storing features; only `SupportedFeaturesExtension.supported_rpc()` stores `True` (`"1"`) when `value == "1"`, and it deletes old `supported-rpc.*` entries not in the new set, preventing accumulation across multiple calls beyond 1024 entries (~70 KB max in `qubes.xml`).
    - For `TemplateVM` / `StandaloneVM`, `CoreFeatures` already caps `boot-mode.*` at 64 entries (`core_features.py:168`).
  - Caught and fixed a formatting/CI failure in `EXP-U7`'s raw patch: `black --check -l 80` failed on double blank lines before `MAX_FEATURES_REQUEST` in `qubes/api/misc.py`, and converted `%` formatting in `qubes/tests/api_misc.py` to f-strings + `assertRaisesRegex`. Re-verified `black --check -l 80`, `pylint 4.2.0` (`10.00/10`), `mypy` (`0` issues), and `pytest` (`test_004` fails behaviorally on unpatched `main`, 23/23 pass with `84dc557e`).
- **Priority judgement (`[bug:low]` vs `[sec:low]`):** Rated `[bug:low]`. Any default qube can stall `qubesd` (availability DoS), with no confidentiality or integrity break across qubes; Qubes OS security policy treats guest-triggered dom0 service DoS as a reliability/availability bug rather than a security bulletin (`[bug:low]`, matching rule 7b's `qrexec-daemon` availability example).
- **Signed commit & built-RPM E2E proof:**
  - PGP-signed commit (`C639016166787AC6`): `84dc557e1c4a3e7ceb7ba451f08e3c1ab5da38dd` on `main` (`d6f47cb426bfe65aff8cc444d37cde7e147d5c3d`).
  - Built real Fedora 41 RPMs on `aws3` and tested live on `aws4-lab-dom0`, restoring signed stock `qubes-core-dom0-4.3.53-1.fc41.noarch.rpm` with `rpm -V` clean afterwards.
  - Public proof: {PROOF_URL}
"""
open(os.path.join(LANE, "VERDICT-01.md"), "w").write(verdict_01)

jq_item = {
    "id": "EXP-U7-ver-core-admin-features-request-limit",
    "lane": "EXP-U7-ver",
    "kind": "new-pr",
    "target": "QubesOS/qubes-core-admin (base main d6f47cb426bfe65aff8cc444d37cde7e147d5c3d; branch fix/features-request-limit)",
    "planned": [
        f"{KIT}/pr.md",
        f"{KIT}/commit-msg.txt",
        f"{KIT}/0001-api-limit-the-number-of-entries-in-qubes.FeaturesReq.patch",
        f"{KIT}/features-request-limit.bundle",
        f"{LANE}/VERDICT-01.md",
    ],
    "proof": PROOF_URL,
    "not_before": "",
    "notes": "PR only (no separate qubes-issues ticket needed per rule 7d: small self-explanatory fix + full built-RPM E2E proof). Bundle features-request-limit.bundle already contains PGP-signed commit 84dc557e1c4a3e7ceb7ba451f08e3c1ab5da38dd (key C639016166787AC6, tree a366001fb13ccd1813dd369396359cf2ee50e784, parent d6f47cb426bfe65aff8cc444d37cde7e147d5c3d) — exact commit SHA built as RPM and tested live. Passes black -l 80, pylint 4.2.0 (10.00/10), mypy (0 issues), pytest (23/23 pass; test_004 fails behaviorally before). merge-tree clean with all main-targeting open core-admin PRs (#997..#1020) and EXP-U5-ver's queued admin.Events PR. Priority proposed: [bug:low] (default @anyvm -> dom0 qubesd availability stall, no confidentiality/integrity break; Qubes treats DoS as non-QSB bug, priority judge may confirm [bug:low]).",
}

open(os.path.join(JQ, "EXP-U7-ver-core-admin-features-request-limit.json"), "w").write(
    json.dumps(jq_item, indent=2) + "\n"
)

verdicts_json = [
    {
        "id": "EXP-U7-01",
        "verdict": "CONFIRMED_READY_FOR_PR",
        "tag": "[bug:low]",
        "signed_commit": "84dc557e1c4a3e7ceb7ba451f08e3c1ab5da38dd",
        "base_commit": "d6f47cb426bfe65aff8cc444d37cde7e147d5c3d",
        "proof_url": PROOF_URL,
        "judge_queue_item": f"{JQ}/EXP-U7-ver-core-admin-features-request-limit.json",
    },
    {
        "id": "EXP-U7-02",
        "verdict": "BUG_CONFIRMED_PATCH_REJECTED_THRASHING_HOLD_TRACKER_ONLY",
        "reason": "Strict all-features comparison in is_preload_outdated() causes permanent preload invalidation confirmed live on aws4-lab-dom0 for Whonix when gui-events-max-delay is unset on the DVM template (QubesWhonixExtension.on_domain_add re-adds gui-events-max-delay=100 on every preload) and for qvm-appmenus when default-menu-items is set without menu-items (appmenus_init injects menu-items on every preload), plus needless preload reboots on dom0 UI menu edits and Whonix default_dispvm override mismatch. qubes-core-admin#1015 already touches is_preload_outdated() and awaits first maintainer review; held tracker-only without commenting on #11372.",
        "judge_queue_item": None,
    },
]
open(os.path.join(LANE, "verdicts.json"), "w").write(json.dumps(verdicts_json, indent=2) + "\n")

summary_md = f"""# EXP-U7-ver: Cross-Provider Sceptical Verification & Built-RPM E2E Summary

Verifier model: Gemini 4 Carbon (`gemini/gemini-4-carbon`) verifying Fable 5.2's `EXP-U7`.

| Finding | Verdict | Action / Queue | Proof / Record |
|---|---|---|---|
| `EXP-U7-01` (`qubes.FeaturesRequest` unbounded entries -> `qubesd` stall & `qubes.xml` bloat) | **CONFIRMED & FIXED** (`[bug:low]`, fixed `black -l 80` formatting issue in `EXP-U7` patch, PGP-signed `84dc557e1c4a3e7ceb7ba451f08e3c1ab5da38dd`, built & tested real `qubes-core-dom0` RPMs before/after/boundary/regression, restored stock `4.3.53-1.fc41` with `rpm -V` clean) | Queued PR-only manifest: `JUDGE-QUEUE/items/EXP-U7-ver-core-admin-features-request-limit.json` | {PROOF_URL} |
| `EXP-U7-02` (preloaded disposables keep stale features & `default_dispvm`) | **BUG CONFIRMED, PATCH REJECTED (LIVE THRASHING / PRELOAD INVALIDATION)** — **HELD TRACKER-ONLY** | None queued (`#1015` already touches `is_preload_outdated()` with 0 maintainer comments yet; strict all-features patch permanently invalidates preloads on Whonix `gui-events-max-delay` unset and `qvm-appmenus` `default-menu-items` cases, confirmed live on `aws4-lab-dom0`) | `EXP-U7-ver/VERDICT-02.md`, `EXP-U7-ver/logs/part-a-u7-02.log` |
"""
open(os.path.join(LANE, "SUMMARY.md"), "w").write(summary_md)
print("ALL_WRITTEN_OK")
