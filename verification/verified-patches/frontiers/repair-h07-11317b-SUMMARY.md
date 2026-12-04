# Repair of `h07`, `11317b` and `h08-01` (neon-80-patch-review §3.1, §3.2, §3.9) — round 2

Run directory (AWS build host): `/srv/qubes-lab/runs/frontiers-20261203/repair-h07-11317b/`
Date: 2026-12-03. Worker: `anthropic/claude-opus-5-5` (implementation and verification).

**Status after round 2:**

- **h07:** the hostile Gemini review (`verify-final-gemini/report.md`) passed it. It has not changed since round 1, and the patch file is byte-identical.
- **11317b:** the review found a real bypass in the first repair (forged `kicksecure` plus `sdwdate-gui-*` tags). It is fixed in round 2.
- **h08-01:** the review found a small nit (an empty `--repoid=""`). It is fixed in round 2.

All tests below pass on `main` and `release4.3`. They are deterministic source-level tests on the AWS build host; nothing ran in the live Qubes OS 4.3.2 VM or dom0.

**The round-2 changes have not been re-reviewed yet.** No Fable or Gemini review has looked at them, so treat a re-review as still to do before these files go into `verified/` or GitHub.

## 0. Round 2: what the hostile review found and what changed

| # | Finding (verify-final-gemini) | What was wrong in the first repair | Fix in round 2 | Proof: first repair → round 2 |
|---|---|---|---|---|
| 1 | **11317b, real bypass** | `_finalize_domain()` ignored the `kicksecure` feature and the `sdwdate-gui-client` / `sdwdate-gui-server` tags. A crafted backup could restore a Fedora AppVM with `kicksecure=1` and both sdwdate tags. The Whonix extension skips its clean-up for any qube with `kicksecure`, so the tags stayed even across qubesd restarts. Under `80-whonix.policy` this gives *silent* (`notify=no`) `sdwdate-gui.Connect` / `ConnectCheck` / `sdwdate.Connect` access from that qube to `sys-whonix`, and from `anon-whonix` to that qube. | `kicksecure` is now validated like `whonix-ws` / `whonix-gw`: if set directly on an AppVM or DisposableVM, it is deleted unless the template has it too. The sdwdate tags follow the rules both upstream add-ons use: `sdwdate-gui-server` only with `whonix-gw` and no `kicksecure`; `sdwdate-gui-client` only with `whonix-ws` and no `kicksecure`, or on a genuine Kicksecure qube (see the note below the table). `anon-vm` / `anon-gateway` now also require "no `kicksecure`", which is what the Whonix extension does. | Reviewer's own script, run unchanged (`logs/11317b-round2-gemini/`): before, `allow` for `evil-sdw-kick` → after, **`deny` on all 5 calls**, right after the restore and after a qubesd restart, on main and r43, with and without the Kicksecure add-on. The forged `kicksecure` is removed. New restore test 005 (the same crafted real archive): first repair **fails** → round 2 **passes**. |
| 2 | **11317b, before-restart path** | If the restore DisposableVM adds the sdwdate tags *after* setting the template, nothing removed them until the next qubesd restart. The same leak showed up in our own test 004 on the first repair: a forged `whonix-ws` let the Whonix extension add `sdwdate-gui-client` during the restore, and the first repair did not remove it. | Covered by the same rule. | New restore test 006 and updated tests 003/004: first repair **fail** → round 2 **pass**. |
| 3 | **h08-01, low nit** | `--repoid=""`, for example from an unset `$REPO`, was filtered out, so all default repositories stayed enabled instead of none. | `get_keys_for_repos()` checks `any(op == 'repoid' for op, _ in repos)`, so an empty `--repoid=` enables nothing (`{}`). After that, `--enablerepo` still adds repositories. | `test_220_c` gets 2 new sub-tests and `tests/h08_repoid_check.py` gets 2 new cases. Both fail on the first repair (`{'qubes-templates-itl': …}` instead of `{}`) and pass in round 2. |
| 4 | Doc note (§3.1 of the round-1 summary) | I wrote that keeping `whonix-ws` / `whonix-gw` on a restored StandaloneVM matches template self-advertisement. That is wrong: only TemplateVMs can self-advertise. | Text corrected in §3 below. The behaviour is unchanged and is an intentional trade-off so that restored Whonix and Kicksecure standalones keep working. | — |

**One deliberate difference from the rule in the request.** The request said to keep `sdwdate-gui-client` only with `whonix-ws` and no `kicksecure`. That is what qubes-core-admin-addon-**whonix** does. But qubes-core-admin-addon-**kicksecure** (`qubeskicksecure`) *adds* `sdwdate-gui-client` to every Kicksecure qube that is not a Whonix qube. Both add-ons are installed in the lab's Qubes OS 4.3.2 dom0: `qubes-core-admin-addon-kicksecure-4.3.2` and `qubes-core-admin-addon-whonix-4.3.7` are listed in `frontiers-20261203/dom0-srpms.txt`.

I tested the literal rule (`logs/11317b-round2-literal-rule/`). With it, genuine Kicksecure qubes lose `sdwdate-gui-client` on a paranoid restore, so `sdwdate-gui.Connect ks-work → sys-whonix` changes from allow to deny until the next qubesd restart. That is the same class of regression neon reported for Whonix. Tests 007 and 119 fail under the literal rule.

So round 2 keeps `sdwdate-gui-client` exactly where one of the two add-ons would set it: `whonix-ws` without `kicksecure`, or `kicksecure` without `whonix-ws` / `whonix-gw`. A forged `kicksecure` on an AppVM is deleted first, so the reviewer's bypass stays closed.

## 1. What was wrong in the published patches (plain English) and what the repair does

| # | Patch | What broke (published patch) | Fix | Proof: published → repaired |
|---|---|---|---|---|
| 1 | `h07-qubes-app-u2f-ctap-main.patch` | Registering a security key (FIDO2 `MakeCredential`) failed in every qube whose `python-fido2` is older than 2.0, and the browser got `CTAP error 0x01`. Debian 13 ships `python3-fido2` 1.2.0, and upstream supports `fido2>=1.1.0`. | `unsigned_extension_outputs={}` is passed only when the installed fido2 has that field (`hasattr(obj, "unsigned_extension_outputs")`). | **6 failures** on fido2 1.1.0, 1.1.3 and 1.2.0 → **81/81 pass** on 1.1.0, 1.1.3, 1.2.0, 2.0.0 and 2.2.1. Unchanged in round 2. |
| 2 | `11317b-qubes-core-admin-client-paranoid-restore-{main,r43}.patch` | A paranoid restore removed the Whonix tags from genuine Whonix qubes: `anon-vm`, `anon-gateway` and `whonix-updatevm`. Checked against the real policy, the restored Whonix templates' `qubes.UpdatesProxy` then goes to **`sys-net` instead of `sys-whonix`**, and a qubesd restart does not repair this. The patch also kept forged `whonix-ws` / `whonix-gw` features, so qubesd put the forged tags back on restart. It never handled `kicksecure` or the `sdwdate-gui-*` tags at all. | Role tags are kept only where the Whonix or Kicksecure add-on would set them, based on `whonix-ws` / `whonix-gw` / `kicksecure` on the qube or its template:<br>• `anon-vm` + `sdwdate-gui-client` need `whonix-ws` without `kicksecure`.<br>• `anon-gateway` + `sdwdate-gui-server` need `whonix-gw` without `kicksecure`.<br>• `sdwdate-gui-client` is also kept on Kicksecure qubes that are not Whonix.<br>• `whonix-updatevm` is kept only on a TemplateVM that has `whonix-ws` or `whonix-gw`.<br>• Any of the three features set directly on an AppVM or DisposableVM is deleted unless its template has it, including when that can't be checked.<br>• Every other `whonix-*` tag is removed. | In-tree: published code with the current tests → **7 fail**; repaired → **27/27 (main), 26/26 (r43)**.<br>Restore tests (real qubes-core-admin + real Whonix & Kicksecure add-ons): published → **6 of 7 fail**; repaired → **7/7 pass**.<br>The existing 7 real-policy tests pass 7/7 with and without the add-ons. |
| 3 | `h08-01-qubes-core-admin-client-qvm-template-{main,r43}.patch` | `--repoid=X --enablerepo=Y` dropped Y. `--repoid=X* --disablerepo=*-testing` still trusted the `-testing` key. `--repoid=""` left every default repository enabled. | `--repoid` is applied first (only matching repositories stay enabled; an empty `--repoid=` enables none), then `--enablerepo` / `--disablerepo` in command-line order. | Real CLI parser: published **5 of 8 cases wrong** → repaired **8/8**.<br>`test_220_c`: 6 sub-tests fail on the published code → pass.<br>Whole `qvm_template` suite: **125 + 21 sub-tests (main), 117 + 21 (r43)**. |

### Patch files (run dir root), single commits

| File | Base | SHA-256 (round 2) |
|---|---|---|
| `h07-qubes-app-u2f-ctap-main.patch` (unchanged) | qubes-app-u2f `main` `c3e581b080c4` | `0c799ad1384c19359a6c3cd175a6bd3bf52bc4a2b5b0477dd565b0f968480a30` |
| `11317b-qubes-core-admin-client-paranoid-restore-main.patch` | core-admin-client `main` `5b0fa8514bfe` | `67d5f08de4940ae366a577debeba69a0aced826da6addcff837b61be20cb7e18` |
| `11317b-qubes-core-admin-client-paranoid-restore-r43.patch` | core-admin-client `release4.3` `57a4b6c6baff` | `1905bd1a0aeb957dc9915629839f26878822f40350184b97ad9cb7a5c5aa0b85` |
| `h08-01-qubes-core-admin-client-qvm-template-main.patch` | core-admin-client `main` `5b0fa8514bfe` | `ccc7433293397fcc4f65b28fc2162d1c458f3fef7914fb5894fbcda0f218da2b` |
| `h08-01-qubes-core-admin-client-qvm-template-r43.patch` | core-admin-client `release4.3` `57a4b6c6baff` | `bad84d91245957f363252e6c5905fc5e54d23da522c93cafaa2f197bfe808813` |

- **Diffs:**
  - `delta/*.delta.diff` is published → repaired: h07 +5/−1, 11317b +357/−5, h08-01 +62/−17.
  - `delta/round2/*.v1-to-v2.diff` is first repair → round 2: 11317b +186/−74 (code and tests), h08-01 +5/−1.
- **Round-1 patch files** (the ones the review examined) are kept in `scratch/round1-exports/` for reference.
- **Commits:**
  - The original author is kept (`faycalbaklouti`).
  - The committer is `sisyphus-dev-ai`, with `GIT_MASTER=1` and the `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>` trailer.
  - The 11317b and h08-01 commit messages now describe the kicksecure / sdwdate handling and the empty `--repoid=` behaviour.
- **Branches** are in this run's clones (`repos/`); `/srv/qubes-lab/repos` was not touched:
  - Single-commit repairs: `repair/11317b-main` `098382f5`, `repair/11317b-r43` `d7f05c36`, `repair/h08-01-main` `a37d90d6`, `repair/h08-01-r43` `a6c37e53`.
  - The first repair is kept as `repair-v1/*`, and the published commits as `old/*`.
  - Series:
    - qubes-core-admin-client `fix/security-hardening` = `6066f6e9` (11317b) + `734e6531` (h08-01).
    - `fix/security-hardening-release4.3` = `52649741` + `f0b939e8`.
    - qubes-app-u2f `fix/security-hardening` = `1447009a`.

## 2. How it was checked, and what kind of evidence this is

Everything is a **source-level test on the AWS build host** (Ubuntu 24.04, Python 3.12.3, pytest 9.2.0; see `logs/02-environment.log`). None of it is a live Qubes OS test, a live qrexec call or a real security key.

**Upstream freshness** (`logs/01-upstream-freshness.log`): every upstream branch was fetched from GitHub again at 21:52 UTC and all heads are unchanged:

- qubes-app-u2f `c3e581b0`
- core-admin-client `5b0fa851` / `57a4b6c6`
- core-admin `afb19463` / `16d5a733`
- core-qrexec `662cbf08` / `205db68a`
- addon-whonix `cc2b3689` / `a844012a`
- addon-kicksecure `a889f199` / `06817cb5` (new in round 2)

**States compared:**

| State | Meaning |
|---|---|
| `base` | Upstream, no patch. |
| `old` | The published patch. |
| `old-newtests` | Published code with the current tests. |
| `v1` | The first repair (the one the review examined). |
| `v1-newtests` | First-repair code with the current tests. This is the before-round-2 run. |
| `new` | The round-2 repair. |
| `series` | 11317b + h08-01 together. |

### 2.1 h07 (unchanged; `logs/h07-final/`)

| fido2 | base | published h07 | repaired h07 |
|---|---|---|---|
| 1.1.0 / 1.1.3 / 1.2.0 | 76 pass, 5 fail (h07 security tests, expected) | **75 pass, 6 fail** (all MakeCredential paths) | **81 pass** |
| 2.0.0 / 2.2.1 | 76 / 5 | 81 pass | **81 pass** |

- Each run is the in-tree `qubesctap/tests` (73) + the tracker's `test_h07_ctap.py` (4) + `tests/test_h07_fido2_compat.py` (4).
- In the compat tests, the browser receives `0x01` with the published patch and the attestation with the repair. Untrusted fields (extra `attStmt` keys, CTAP 2.2 key 6, unknown keys) are still dropped on every version.
- fido2 1.1.0 together with its own cryptography 39.0.2 gives the same result (`logs/h07-crypto39/`).
- The repair removes the published patch's pylint `E1123` and mypy `call-arg` findings (`logs/lint/h07-lint-SUMMARY.txt`).
- The Gemini review independently passed h07, including CBOR from a 2.2.1 client sent to a 1.x client with key 6 set.

### 2.2 11317b (`logs/11317b-round2/`, `scripts/20-run-11317b.sh`)

Test suites:

- **A — in-tree tests:** `qubesadmin/tests/backup/dispvm.py`. `test_112` is updated, and tests 114–119 are added:
  - 114: genuine Whonix qubes keep their tags, including the sdwdate tags.
  - 115: forged Whonix features and tags are removed.
  - 116: a Whonix StandaloneVM keeps `anon-vm` and `sdwdate-gui-client` but loses `whonix-updatevm`.
  - 117: an unreadable template check fails closed.
  - 118: the reviewer's forged `kicksecure` + sdwdate case.
  - 119: genuine Kicksecure qubes keep `sdwdate-gui-client` but lose forged `sdwdate-gui-server` / `anon-vm`.
- **B — existing real-policy tests:** the 7 tests in `tests/test_11317b_real_policy.py`, unchanged tracker copy.
- **C:** B with the real Whonix **and** Kicksecure add-ons loaded.
- **D — restore tests:** `tests/test_11317b_whonix_restore.py`, with both add-ons loaded. It uses real qubes-core-admin, real qrexec policy and real `BackupRestore`.
  - 001: Whonix templates and qubes restored together.
  - 002: Whonix AppVMs restored onto Whonix templates that are already installed.
  - 003: five forged non-Whonix qubes.
  - 004: a real format-v4 archive with Whonix qubes plus a forged qube.
  - 005: the reviewer's crafted real archive (`kicksecure=1` + sdwdate tags).
  - 006: a compromised restore DisposableVM sets the sdwdate tags after the template.
  - 007: genuine Kicksecure qubes restored onto an installed Kicksecure template.

| Suite (main / r43) | base | published | published + current tests | first repair (v1) | v1 + current tests | **round 2** | **series** |
|---|---|---|---|---|---|---|---|
| A in-tree | 17 / 16 pass | 21 / 20 pass | **7 fail** | 25 / 24 pass | **7 fail** | **27 / 26 pass** | **27 / 26 pass** |
| B real-policy (7) | 6 fail | 7 pass | 7 pass | 7 pass | 7 pass | **7 pass** | **7 pass** |
| C real-policy + both add-ons (7) | 6 fail | 7 pass | 7 pass | 7 pass | 7 pass | **7 pass** | **7 pass** |
| D restore (7) | 4 fail (003–006) | **6 fail** (001–006) | 6 fail | **4 fail** (003–006) | 4 fail | **7 pass** | **7 pass** |

Test 007 (genuine Kicksecure) passes in every state. The round-2 change does not break Kicksecure qubes.

The literal rule from the request would make it fail (`logs/11317b-round2-literal-rule/`).

D test 005, the reviewer's crafted archive:

| | first repair (v1) | round 2 |
|---|---|---|
| `evil-sdw-kick` after restore | `kicksecure=1`, `sdwdate-gui-client` and `sdwdate-gui-server` kept | feature and both tags **removed** |
| `sdwdate-gui.Connect` / `ConnectCheck` / `sdwdate.Connect` `evil-sdw-kick` → `sys-whonix` | **allow** (also after a qubesd restart) | **deny** (also after a restart) |
| `sdwdate-gui.Connect` `anon-whonix` → `evil-sdw-kick` | **allow** | **deny** |

The round-1 findings still hold in round 2 (D test 001). With the published 11317b:

- The restored Whonix templates' `qubes.UpdatesProxy` goes to `sys-net`, and stays there after a qubesd restart.
- `qubes.OpenURL` from `anon-whonix` to a normal qube changes from deny to ask.

With round 2, everything matches upstream: `sys-whonix`, deny, and `anon-whonix` → `sys-whonix` sdwdate allowed.

These are policy decisions computed from real qubesd state and the real policy files, with every qube reported as running. **No claim is made about live traffic.**

### 2.3 h08-01 (`logs/h08-round2/`, `scripts/30-run-h08.sh`)

| Command line (real qvm-template parser → `get_keys_for_repos()`) | published | v1 | **round 2** |
|---|---|---|---|
| default | itl | itl | itl |
| `--repoid=qubes-templates-itl* --disablerepo=*-testing` | itl + **itl-testing** | itl | itl |
| `--repoid=qubes-templates-itl --enablerepo=qubes-templates-community` | itl (**community dropped**) | itl + community | itl + community |
| `--disablerepo=*-testing --repoid=qubes-templates-*` | **all four** | itl + community | itl + community |
| `--repoid=` (empty) | **itl** | **itl** | **none** |
| `--repoid= --enablerepo=qubes-templates-community` | **itl + community** | **itl + community** | community |
| `--enablerepo=*-testing` / `--repoid=qubes-templates-community-testing` | unchanged | unchanged | unchanged |

The in-tree `qvm_template.py` suite gives these results:

| | base | published + current tests | v1 + current tests | **round 2** | **series** |
|---|---|---|---|---|---|
| main | 123 pass | **6 sub-tests fail** | **2 sub-tests fail** (empty `--repoid`) | **125 pass, 21 sub-tests** | **125 + 21** |
| r43 | 115 pass | **6 sub-tests fail** | **2 sub-tests fail** | **117 pass, 21 sub-tests** | **117 + 21** |

### 2.4 Applying the patches, the full suite, lint and secret scan

- **Applying the patches** (`logs/51-apply-check.log`, round-2 files): each step runs `git apply --check --whitespace=error` and then `git am --whitespace=error`.
  - Each patch applies on its own, and the result is identical to the tested branch.
  - **11317b → h08-01 and h08-01 → 11317b both apply cleanly on `main` and on `release4.3`**, and both orders give the same tree.
- **Whole upstream qubesadmin unit suite** (`logs/full-suite/`, the same `unittest discover` command as upstream `run-tests`, run sequentially):
  - It ran 885 → 897 tests on main and 814 → 826 on r43, with **no new failures**.
  - The same 13 GUI-dependent tests fail on `base` and `series` (11 `qvm_run`, 2 `qvm_start_daemon`).
- **pylint** (upstream `.pylintrc` and CI flags, `logs/lint/cac-lint-SUMMARY.txt`): round 2 adds **0** messages compared with the first repair and with the published 11317b. h08-01 still removes 2 `R1702` messages compared with the published patch.
- **mypy:** no new findings compared with the first repair, on either branch.
- **Secret scan** with the tracker's `secret_scan.py` patterns plus local credential paths: PASS (`logs/70-secret-scan.log`).

## 3. Design choices and limits (please challenge these in the re-review)

1. **Only an AppVM's or DisposableVM's own `whonix-ws` / `whonix-gw` / `kicksecure` is checked against its template.**
   - On a TemplateVM or StandaloneVM these features are accepted, because there is no template to compare with.
   - For TemplateVMs this matches upstream: both add-ons let a TemplateVM declare `whonix-ws`, `whonix-gw` or `kicksecure` itself through `qvm-features-request`.
   - For StandaloneVMs it does **not** match upstream, because a StandaloneVM cannot self-advertise. Keeping the features is a deliberate trade-off so that restored Whonix and Kicksecure standalones keep working.
   - So a malicious backup can still restore a template or standalone that *claims* to be Whonix or Kicksecure, and it then gets the matching role tags. They grant the Whonix status RPCs and silent `sdwdate-gui.Connect` to `sys-whonix`, but no new network access.
   - `whonix-updatevm` on a StandaloneVM is always removed. With the tag it would get new network access through `sys-whonix`'s update proxy; without it, the update-proxy policy denies the request.
2. **`whonix-updatevm` is kept only on TemplateVMs that have `whonix-ws` or `whonix-gw`,** as the original task asked. A non-Whonix template that the user tagged by hand to update over Tor loses the tag on a paranoid restore and must be tagged again with `qvm-tags <template> add whonix-updatevm`.
3. **Restoring from a non-dom0 management qube needs extra permissions on the restored qubes:** `admin.vm.feature.CheckWithTemplate`, `admin.vm.property.Get +template` and `admin.vm.feature.Remove`. Without them, the role tags are removed and directly-set role features are dropped (fail closed, test 117). Restoring from dom0, the usual case, is not affected.
4. **Order of the role rules.** These are applied only to tags the restore is deciding about; nothing new is added:
   - The Whonix rules (`anon-*`, `sdwdate-gui-*`) apply only when the effective `kicksecure` is unset.
   - The Kicksecure rule (`sdwdate-gui-client`) applies only when the effective `whonix-ws` / `whonix-gw` are unset.
   - This mirrors `qubeswhonix.apply_tags_and_features()` and `qubeskicksecure.apply_tags()`.
5. **h08-01 and DNF:**
   - dnf4 rejects `--repo` together with `--disablerepo`, and treats `--repo` + `--enablerepo` as the union of both.
   - dnf5 rejects `--repo` together with either option.
   - dom0's repository and key filter now follows what the user typed, and becomes smaller whenever anything is disabled or `--repoid` is empty.
   - `qvm-template repolist` is unchanged upstream behaviour.

## 4. Found while verifying, not changed (outside the requested scope)

- **h07:** the published patch adds pylint `W0212` (the redundant `wrapped_resp._raw_ok = None`) and `R0916` (the 10-condition `if` in `ClientPINResponse.__post_init__`).
- **11317b:** the published patch carries 11 pylint findings that base does not have: missing docstrings, long lines, two test names longer than 60 characters, and two `E1101` on mocks.
- **h08-01:** the published patch keeps `C0103` (`op`) and `C0301`. On main it also keeps `R0915`.
- None of these are new in the repair. Upstream's pylint CI job would report them.

## 5. How to reproduce

```
R=/srv/qubes-lab/runs/frontiers-20261203/repair-h07-11317b
bash $R/scripts/10-run-h07.sh rerun base old new                      # h07 x 5 fido2 versions
BRANCHES=main bash $R/scripts/20-run-11317b.sh rerun base old old-newtests v1 v1-newtests new series
BRANCHES=r43  bash $R/scripts/20-run-11317b.sh rerun base old old-newtests v1 v1-newtests new series
bash $R/scripts/21-run-gemini-repro.sh rerun-gemini                    # reviewer's script, unchanged
bash $R/scripts/30-run-h08.sh rerun base old old-newtests v1 v1-newtests new series
bash $R/scripts/51-apply-check.sh && bash $R/scripts/60-full-suite.sh
```

Every log starts with the exact HEAD, the file hashes and the module paths that were imported. Round-1 results of record are kept in `logs/superseded/`.

**Quick "am I affected?" checks.** Only systems where somebody installed the *published* (unrepaired) patch files are affected; none of this is upstream code.

- **h07, in the qube running `qubes-ctapproxy`:**
  `python3 -c 'import inspect, importlib.metadata as m, qubesctap.protocol as p; print(m.version("fido2"), "unsigned_extension_outputs={}" in inspect.getsource(p))'`
  You are affected if it prints a version below 2.0 together with `True`.
- **11317b, in dom0:**
  `f=$(python3 -c 'import qubesadmin.backup.dispvm as d; print(d.__file__)'); grep -c "startswith(('backup-restore-', 'whonix-'))" $f; grep -c "_legit_whonix_feature" $f; grep -c "ROLE_TAG_FEATURES" $f`
  - A non-zero first count means the published patch is installed.
  - A non-zero second count means the first repair is installed (it has the kicksecure / sdwdate gap).
  - Only the round-2 code contains `ROLE_TAG_FEATURES`.
  - After a paranoid restore, check each restored qube with `qvm-tags <qube> list`:
    - `anon-vm` / `sdwdate-gui-client` should appear only on Whonix-Workstation qubes (`sdwdate-gui-client` also on Kicksecure qubes).
    - `anon-gateway` / `sdwdate-gui-server` should appear only on Whonix-Gateway qubes.
  - `qvm-features <appvm> kicksecure` should be empty unless the AppVM's template is Kicksecure.
  - Remove wrong entries with `qvm-tags <qube> del <tag>` and `qvm-features --unset <qube> kicksecure`.

## 6. Safety and scope of this run

- All work and output stayed in this run directory on AWS. The only exception is that upstream unit tests created their own fixed `/tmp/test.lock` on the build host; it was left in place because other sessions may share it.
- The reviewer's directory `verify-final-gemini/` was only read and its script executed. Its temporary files went to this run's `scratch/`.
- No dom0, no `/srv/qubes-lab/vm`, no `virtgpu*` directory and no local large files were touched.
- `/srv/qubes-lab/tracker` and `/srv/qubes-lab/repos` were not modified by this run, and nothing was pushed.
- **Note for the parent session:** `tracker/patches/verified/core-python/` currently holds this run's **round-1** files for 11317b and h08-01. They were copied there at 21:04 by another session and are uncommitted:
  - `11317b-…-main.patch` `4cd820ab…`
  - `11317b-…-r43.patch` `576449d5…`
  - `h08-01-…-main.patch` `00cd667f…`
  - `h08-01-…-r43.patch` `4cbe28d9…`

  These are the versions the hostile review flagged, so they should be replaced by the round-2 files above once those are accepted. The tracker's `h07-qubes-app-u2f-ctap-main.patch` is already identical to the current one (`0c799ad1…`).
- **Still open:**
  - A hostile re-review (Fable + Gemini) of the round-2 11317b and h08-01 changes.
  - Live testing in the Qubes OS 4.3.2 lab, if a live result is wanted.
