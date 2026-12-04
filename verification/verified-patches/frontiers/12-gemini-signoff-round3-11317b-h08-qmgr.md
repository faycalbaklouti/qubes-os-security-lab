# Hostile Round-3 Verification Verdict (`gemini/gemini-4-carbon`)

- **Overall Verdict:** **`PASS` (6/6 patch files)**
- **Workspace:** `/srv/qubes-lab/runs/frontiers-20261203/verify-final-gemini/r3/` on `aws` (`tracker/`, `repos/`, `dom0`, and local `/tmp` untouched).

| # | Patch File | SHA-256 (first 16) | `git am --whitespace=error` | Verdict | Verification Summary |
|---:|---|---|---|---|---|
| 1 | `repair-h07-11317b/11317b-qubes-core-admin-client-paranoid-restore-main.patch` | `67d5f08de4940ae3` | `PASS` (standalone & fwd/rev w/ `h08-01` on `5b0fa8514bfe`) | **`PASS`** | Round-2 reproducer (`test_11317b_sdwdate_kicksecure.py`) now strips forged `kicksecure` and both `sdwdate-gui-*` tags (`5/5` policy checks `deny` immediately after restore and after `qubesd` restart). New round-3 adversarial matrix (`11317b-h08.log`) verified: genuine Kicksecure `AppVM` keeps `sdwdate-gui-client` while losing forged `whonix-ws`/`whonix-gw`/`anon-*`/`sdwdate-gui-server`/`whonix-updatevm`; genuine Whonix `AppVM` keeps `anon-vm` + `sdwdate-gui-client`; contradictory `kicksecure=1`+`whonix-*=1` `TemplateVM` loses all `anon-*`/`sdwdate-gui-*` tags; empty `""` features on `fedora-40` are not treated as providing role features. |
| 2 | `repair-h07-11317b/11317b-qubes-core-admin-client-paranoid-restore-r43.patch` | `1905bd1a0aeb957d` | `PASS` (standalone & fwd/rev w/ `h08-01` on `57a4b6c6baff`) | **`PASS`** | Identical behaviour and `PASS` across both round-2 reproducer and round-3 adversarial Kicksecure/Whonix matrix. |
| 3 | `repair-h07-11317b/h08-01-qubes-core-admin-client-qvm-template-main.patch` | `ccc7433293397fcc` | `PASS` (standalone & fwd/rev w/ `11317b` on `5b0fa8514bfe`) | **`PASS`** | Verified via `qvm_template.get_parser()` (`11317b-h08.log`): `--repoid=""` -> `[]`, `--repoid=" , "` -> `[]`, `--repoid="" --enablerepo=qubes-templates-community` (both orders) -> `['qubes-templates-community']`, `--repoid="" --enablerepo=* --disablerepo=*-testing` -> `['qubes-templates-community', 'qubes-templates-itl']`. |
| 4 | `repair-h07-11317b/h08-01-qubes-core-admin-client-qvm-template-r43.patch` | `bad84d91245957f3` | `PASS` (standalone & fwd/rev w/ `11317b` on `57a4b6c6baff`) | **`PASS`** | Identical `PASS` on all `--repoid=""` and `--enablerepo`/`--disablerepo` combinations. |
| 5 | `final-qmgr/qubes-manager-main.patch` | `b3a1c649a0b603d4` | `PASS` (`d7d1016f4cfc`) | **`PASS`** | **`77/77` passed** (`qmgr.log`): all `73/73` existing tests (`15` Lane-4 + `52` Gemini + `6` Opus `test_verify_final_opus.py`) + `4/4` new round-3 state-machine tests (`test_qmgr_r3_extra.py`: sub-minute `0 min` spinbox expiry -> `Apply` -> edit -> `OK`, newly ticked `Apply` -> expiry -> edit -> `OK`, post-expiry explicit spinbox duration change -> `OK`, and transient `write_firewall_conf` `QubesException` retry). |
| 6 | `final-qmgr/qubes-manager-r43.patch` | `179248d73972a53b` | `PASS` (`15f8d8e19309`) | **`PASS`** | **`77/77` passed** (`73/73` existing + `4/4` new round-3 state-machine tests). |

## Artifacts in `/srv/qubes-lab/runs/frontiers-20261203/verify-final-gemini/r3/`
- `git-am.log`, `check_git_am_r3.sh` — `git apply --check --whitespace=error` & `git am --whitespace=error` checks for all 6 patches (standalone and series fwd/rev).
- `11317b-h08.log`, `run_11317b_h08_r3.py` — Round-2 reproducer re-run + round-3 Whonix/Kicksecure/empty-feature adversarial restore matrix + `h08-01` `--repoid=""` checks (`main` & `r43`).
- `qmgr.log`, `run_qmgr_r3.sh`, `test_qmgr_r3_extra.py` — `77/77` `qubes-manager` GUI/firewall/rich-text tests on `main` and `r43`.
