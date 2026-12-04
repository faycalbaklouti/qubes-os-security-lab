# Saturation Audit Lane S8 — Coverage Ledger v2 (Whonix 18 & Kicksecure)

- **Audit Date:** 2026-12-04 (v2 updated after opposite-family review `verify-opus-s8`)
- **Workspace:** `/srv/qubes-lab/runs/saturation-20261204/lane-s8/`
- **Scope:** All 19 assigned Whonix 18, Kicksecure, and Qubes-Whonix/Kicksecure integration repositories audited on top of existing verified tracker patches (`onion-grater-main.patch`, `sdwdate-main.patch`, `qubes-whonix-main.patch`, `qubes-core-admin-addon-whonix.patch`) and retracted/refuted ledger (`WITHDRAWN.md`).
- **Source Tree Hygiene:** `/srv/qubes-lab/repos/` and `/srv/qubes-lab/tracker/` untouched. Note: `/srv/qubes-lab/repos/sdwdate-gui` was at `bd10070` (`2026-09-15`); `lane-s8/work/sdwdate-gui` fetched and rebased cleanly onto current upstream `3b694602a5410216238ec145d9298828e1d9b232` (`2026-12-04`) without modifying `/srv/qubes-lab/repos/sdwdate-gui`.

## Summary Statistics (Post-Opus-v2 Review)

- **Repositories Audited:** 19 / 19 (100%)
- **Repositories with Verified Unpatched Defects / Hardening Fixes:** 7 (`whonix-firewall`, `tirdad`, `qubes-whonix`, `sdwdate-gui`, `tor-ctrl`, `anon-gw-anonymizer-config`, `qubes-core-admin-addon-kicksecure`)
- **Active Verified Findings:** 11 Non-QSB (`LOW-MEDIUM` / `LOW` — 0 QSBs; nothing above `LOW-MEDIUM` after live adversarial recalibration)
- **Explicitly Retracted Sub-Claims:** 2 (`S8-TIR-01` kCFI kernel panic claim retracted — kept strictly as C prototype hygiene; `S8-SG-02` socket exposure claim retracted and `DirectoryMode=0700` regression removed)
- **Clean / Baseline-Patched Repositories:** 12 (`privleap`, `uwt`, `security-misc`, `helper-scripts`, `systemcheck`, `anon-connection-wizard`, `anon-ws-disable-stacked-tor`, `qubes-template-whonix`, `qubes-app-linux-tor`, `qubes-core-admin-addon-whonix`, `onion-grater`, `sdwdate`)

## Per-Repository Audit Ledger

| # | Repository | Audited Base SHA | Baseline Hardening Layer | Tracked Files | Key Audited Surfaces | Status (v2) | Deliverables |
|---|---|---|---|---:|---|---|---|
| 1 | `whonix-firewall` | `989ce72a5d732ef911a6092b747098ea7cffe6ad` | None | 65 | `usr/bin/whonix-workstation-firewall`, `usr/bin/whonix-gateway-firewall`, `usr/libexec/whonix-firewall/firewall-common` | **DEFECTS (2): S8-WF-01, S8-WF-02** | `patches/whonix-firewall.patch`, `tests/test_whonix_firewall.sh`, `logs/whonix-firewall-{pre,post}.log` |
| 2 | `tirdad` | `53fd4356197d556dee3fac0e08cd9f30c1966c17` | None (`AGENTS.md` PR #3/#4 rules enforced) | 30 | `module/tirdad.c`, `module/Makefile`, `Makefile` | **DEFECTS (2): S8-TIR-02, S8-TIR-03** *(S8-TIR-01 kCFI panic retracted; prototype match kept as hygiene)* | `patches/tirdad.patch`, `tests/test_tirdad.sh`, `logs/tirdad-{pre,post}.log` |
| 3 | `qubes-whonix` | `a5f177505bf505ccdc07c8a177b2572800af1503` | `fix/security-hardening` (`cf8aa8e`, 4 commits in `qubes-whonix-main.patch`) | 79 | `usr/lib/qubes-whonix/replace-ips`, `usr/bin/qubes-remote-support-*`, `etc/qubes-rpc/*`, `usr/lib/qubes-whonix/*` | **DEFECT (1 on top of baseline): S8-QW-01** | `patches/qubes-whonix.patch`, `tests/test_qubes_whonix.py`, `logs/qubes-whonix-{pre,post}.log` |
| 4 | `sdwdate-gui` | `3b694602a5410216238ec145d9298828e1d9b232` *(rebased from local mirror `bd100709`)* | None | 59 | `sdwdate_gui_{server,client,shared,config_read}.py`, `etc/qubes-rpc/sdwdate-gui.ConnectCheck`, `usr/libexec/sdwdate-gui/*`, `usr/lib/systemd/*`, `debian/sdwdate-gui.postinst` | **HARDENING + PACKAGING (2): S8-SG-01, S8-SG-03** *(S8-SG-02 retracted; `DirectoryMode=0700` removed)* | `patches/sdwdate-gui.patch`, `tests/test_sdwdate_gui.sh`, `logs/sdwdate-gui-{pre,post}.log` |
| 5 | `tor-ctrl` | `38d752d3b112c1dc2df6426ae3d9819b86795cb0` | None | 25 | `usr/bin/tor-ctrl`, `usr/bin/tor-ctrl-onion`, `usr/bin/tor-ctrl-stream` | **DEFECT (1): S8-TC-01** | `patches/tor-ctrl.patch`, `tests/test_tor_ctrl.sh`, `logs/tor-ctrl-{pre,post}.log` |
| 6 | `anon-gw-anonymizer-config` | `d85b0131e52a52abda4441bdda40bfec8c591e91` | None | 93 | `usr/bin/anon-verify`, `usr/bin/anon-auth-autogen`, `usr/libexec/anon-gw-anonymizer-config/*`, `etc/tor/*`, `usr/share/tor/*` | **DEFECTS (2): S8-AG-02, S8-AG-01** | `patches/anon-gw-anonymizer-config.patch`, `tests/test_anon_gw_anonymizer_config.sh`, `logs/anon-gw-anonymizer-config-{pre,post}.log` |
| 7 | `qubes-core-admin-addon-kicksecure` | `a889f1999fff7f2df297dab444fa265da4e5ffe4` | None | 15 | `qubeskicksecure/__init__.py`, `setup.py`, `rpm_spec/*`, `README.md` | **DEFECT (1): S8-KS-01** *(v2 verified via real `qubes-core-admin` `fire_event`)* | `patches/qubes-core-admin-addon-kicksecure.patch`, `tests/test_qubeskicksecure.py`, `logs/qubes-core-admin-addon-kicksecure-{pre,post}.log` |
| 8 | `privleap` | `2ecb29c9809a151a5f6e3165af342ac4c642b8ac` | None (`SDW-02` previously refuted) | 63 | `privleapd.py`, `privleap.py`, `leaprun.py`, `leapctl.py`, `shim.py` | **CLEAN** | — |
| 9 | `uwt` | `3d83e12dcbc7f7b02280e03a611e298ade443a49` | None | 52 | `usr/libexec/uwt/{uwtwrapper,uwtexec,uwt.sh}`, `usr/bin/*.anondist`, `time_privacy` | **CLEAN** | — |
| 10 | `security-misc` | `9535bf8e9c37bb65d1b4cabb39b7f6bc5ee9f29f` | None | 213 | `etc/sysctl.d/*`, `etc/default/grub.d/*`, `usr/libexec/security-misc/*`, PAM/polkit/modprobe | **CLEAN** | — |
| 11 | `helper-scripts` | `12ff2169266561e0eb205faa2ad4c87365b5ed69` | None | 470 | `usr/libexec/helper-scripts/*.bsh`, `safe-rm`, `sanitize-string`, `strict_config_parser` | **CLEAN** | — |
| 12 | `systemcheck` | `cf0f6e9cd02d5348890b672ce89efae3ccd1b5ea` | None | 114 | `usr/bin/systemcheck`, `usr/libexec/systemcheck/{preparation.bsh,check_*.bsh}` | **CLEAN** | — |
| 13 | `anon-connection-wizard` | `c0e4a55537f5afe78c4cc13c1fd845b82b6bd7d5` | None | 12 | Meta/transition package files | **CLEAN** | — |
| 14 | `anon-ws-disable-stacked-tor` | `0f08b4de278b503b3bda4faaeeb616ee7e3b3982` | None | 75 | `anon-ws-disable-stacked-tor`, `systemd-socket-proxyd` units | **CLEAN** — live-tested `systemd-socket-proxyd` IPv6 `addr:port` syntax | — |
| 15 | `qubes-template-whonix` | `8f1826200a56dcb4e710685fe31ac1bd2d6fad78` | None | 19 | Template builder definitions | **CLEAN** | — |
| 16 | `qubes-app-linux-tor` | `c1a9dc8ba9bf6b7aea889bb5ca9ebe134a71f8e7` | Excluded per `WITHDRAWN.md` (`XSW-12d`) | 25 | Deprecated Qubes Tor scripts (not shipped in Qubes 4.3) | **CLEAN / DEPRECATED** | — |
| 17 | `qubes-core-admin-addon-whonix` | `cc2b3689c8e0b1f7776dd377043887e4b9302dff` | `qubes-core-admin-addon-whonix.patch` (4 commits) | 17 | `qubeswhonix/__init__.py`, `80-whonix.policy` | **CLEAN (post-baseline)** | — |
| 18 | `onion-grater` | `83b58299ff12da860cb88c40fccc92eadeeb59dd` | `fix/security-hardening` (`069d2aa`, 10 commits in `onion-grater-main.patch`) | 36 | `onion-grater`, `onion-grater-merger`, `40_bisq.yml` | **CLEAN (post-baseline)** | — |
| 19 | `sdwdate` | `3587cf463a49f55219c000c6d3a736db57ca3061` | `fix/security-hardening` (`bfe6508`, `sdwdate-main.patch`) | 78 | `sdwdate/*`, `url_to_unixtime`, `sclockadj` | **CLEAN (post-baseline)** | — |
