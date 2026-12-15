# EXP-U23 Summary: Qubes Admin API Exposure to Management and GUI Qubes

Defensive review and Hypothesis-driven property testing of what non-dom0 management and GUI qubes (`sys-gui` in restricted `ro` mode, `sys-audio`, `disp-mgmt-*`, and the paranoid backup restore DisposableVM under `85-admin-backup-restore.policy`) can reach through the Qubes Admin API on shipped Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`), compared against `qubes-core-admin` `release4.3` (`d092db8b`) and `main` (`d6f47cb4`).

Two new security boundary escapes (`EXP-U23-01` and `EXP-U23-04`) were confirmed end to end in a private nested Qubes OS 4.3.2 lab (`u23` on `aws3`, KVM, KSM on at L0, dom0 `boot_id=0f07d9e6-2e68-42df-b0ed-bdef465f7ae0`), patched with minimal upstream fixes against `main` `d6f47cb4`, and verified with three-arm live E2E runs plus three-arm unit tests and regressions. One finding (`EXP-U23-02`) reproduced an already-reported and fixed bug (`QubesOS/qubes-issues#11371` / `QubesOS/qubes-core-admin#1014`), and one low-severity metadata leak (`EXP-U23-03`) is documented as tracker-only.

## Ranked findings

| Rank | ID | Severity / Tag | Component | Summary | Config | Boundary crossed | Evidence tier | Status |
|---|---|---|---|---|---|---|---|---|
| 1 | `EXP-U23-01` | MEDIUM (`sec:mid`) | `qubes-core-admin` (`qubes/ext/backup_restore.py`) | Paranoid backup restore lets a restored qube set `default_dispvm` to any existing host disposable template and read its private volume on boot via default `qubes.VMShell` `@dispvm` policy | Default (`qvm-backup-restore --paranoid-mode`) | Restored untrusted qube -> host disposable template confidentiality | Live 3-arm E2E + 2 live regressions + 3-arm unit tests (`main` `d6f47cb4`) | New; patched (`finding-01/patch/0001-ext-backup_restore-restrict-restored-default_dispvm.patch`) |
| 2 | `EXP-U23-04` | MEDIUM (`sec:mid`) | `qubes-core-admin` (`qubes/ext/admin.py`) | `backup-restore-*` tags are unprotected, letting a `ro` GUI domain (or any qube with `admin.vm.tag.Set`) self-tag `backup-restore-mgmt` and gain `85-admin-backup-restore.policy` rights (global VM creation, `vault` enumeration, writes to out-of-scope restoring qubes); also closes dom0-side root cause of `#11358` | Opt-in `sys-gui` (`ro`) / default paranoid restore | Scoped non-dom0 qube -> `dom0` Admin API policy boundary | Live 3-arm E2E + 5-item regression + 3-arm unit tests (`main` `d6f47cb4`) | New; patched (`finding-04/patch/0001-ext-admin-let-only-dom0-change-backup-restore-tags.patch`); note interaction with `#1010` |
| 3 | `EXP-U23-02` | MEDIUM (`bug:mid`) | `qubes-core-admin` (`qubes/ext/{gui,audio}.py`) | Disposables of out-of-scope templates retain system-default `guivm-*` / `audiovm-*` protected tags across `qubesd` restart, exposing them to `sys-gui` (`ro`) and `sys-audio` | Opt-in (`default_guivm=sys-gui` / `default_audiovm=sys-audio`) | `sys-gui` (`ro`) / `sys-audio` -> out-of-scope template's disposables | Live stock reproduction (`finding-02/poc/check-stock.log`, `data-path-stock.log`; no private-volume data copy achieved) | Duplicate of open `#11371` / PR `#1014` (do not re-file) |
| 4 | `EXP-U23-03` | LOW (`bug:low`) | `qubes-core-admin` (`qubes/api/admin.py`, `qubes/ext/admin.py`) | `admin.vm.Stats` (R4.3.2 / `release4.3`, fixed on `main` `4c9e3d0b`) streams live CPU/memory stats for 6 out-of-scope qubes (439 events), and `admin.pool.volume.List` (R4.3.2, `release4.3`, and `main` `d6f47cb4`) lists all 42 `vm-pool` volumes including `vault` to a `ro` GUI domain | Opt-in `sys-gui` (`ro`) | `ro` GUI domain -> out-of-scope qube existence and activity metadata | Live stock reproduction (`finding-03/poc/events-scan.txt`, `f03-pool-volume-list-sys-gui.log`) | Tracker-only (code analysis, no user report) |

## Call matrix and Hypothesis property-testing summary

Every call ran from inside the source qube via `qrexec-client-vm` through the real dom0 qrexec policy daemon and `qubesd` socket (`lab-host-aws3/proptest.py`, Hypothesis `6.155.7`, seed `2326`), forcing a `qubes.xml` flush and diffing canonical XML of all domains, global properties, labels, pools, `firewall.xml`, and `notes.txt` after every non-refused call. Across 98 `admin.*` methods, 9 `policy.*` services, and 32 device methods (`block`, `mic`, `pci`, `usb` x 8) and 13,631 total live calls:

| Source qube | Policy tested | Total calls | Matrix / Sweep / Fuzz | Allowed / Non-denied | Hard invariant violations | Out-of-scope power changes | Evidence |
|---|---|---|---|---|---|---|---|
| `sys-audio` | Shipped `qvm.sys-audio` + `qvm.default-audiovm` | 4,106 | 1,756 / 880 / 1,470 | 109 (denied 3,997) | 0 | 0 | `lab-dom0/analysis-sys-audio.txt`, `lab-dom0/calls-full.jsonl`, `lab-dom0/calls-full2-audio.jsonl` |
| `sys-gui` | Shipped `qvm.sys-gui` (`admin-global-permissions: ro`) + `qvm.default-guivm` | 5,954 | 1,756 / 2,728 / 1,470 | 743 (denied 5,211) | 0 | 0 | `lab-dom0/analysis-sys-gui.txt`, `lab-dom0/calls-full2-gui.jsonl` |
| `e2e-u23-rmgmt` | Shipped `85-admin-backup-restore.policy` (`backup-restore-mgmt` + `tag-created-vm-with`) | 3,571 | 1,792 / 792 / 987 | 302 (denied 3,269) | 0 | 0 | `lab-dom0/analysis-rmgmt.txt`, `lab-dom0/calls-full2-rmgmt.jsonl` |
| `disp-mgmt-*` | Shipped `qubessalt.qrexec_policy()` (source review) | - | - | 0 `admin.*` grants (only `qubes.Filecopy`, `qubes.VMShell`, `qubes.VMRootShell` to target VM) | - | - | `covered-clean.md` |

In addition, `lab-dom0/events_probe.sh` subscribed `sys-gui` (`ro`) and `sys-audio` to `admin.Events` (`dom0` and `e2e-u23-in1`) and `admin.vm.Stats` (`dom0`) while mutating out-of-scope `vault` and `e2e-u23-out1` (`lab-dom0/events-scan.txt`, `lab-dom0/events-probe.log`). No secret marker (`lab-dom0/secret.txt`) appeared in any call or event stream.

## Clean surfaces audited

Full details, line-number guard citations, and edge-case logs are in `covered-clean.md` and `edgecases.txt`:
- Target decoding and `uuid:` handling (`qubes/api/__init__.py:103,313`): 152 uppercase-UUID probes and all keyword/unknown targets under `@anyvm` were refused by policy or `qubesd`.
- `policy.*` services: refused for every source (`include/admin-policy-{ro,rwx}` empty).
- Global write APIs from `sys-gui` (`ro`): all 166 `admin.vm.Create*`, `CreateDisposable`, and `Remove` calls refused; 0 non-refused writes to `dom0` or out-of-scope qubes.
- `admin.vm.List` (`qubes/ext/admin.py:95`), `admin.Events` (`qubes/ext/admin.py:133`, `QubesMgmtEventsDispatcher`), `admin.vm.feature.Set/Remove` (`PROHIBITED_FEATURES`), `admin.vm.volume.CloneFrom/CloneTo` (32-char `secrets.choice` token), `admin.backup.Info`, `admin.vm.notes.Get/Set`, and `disp-mgmt-*` (`qubessalt/__init__.py:329-375`) all held up cleanly within their documented policies.

## Key verification highlights

- `EXP-U23-01` (`finding-01/report.md`): Live paranoid restore of `qubes-backup-2026-12-13T162208` let restored `e2e-u23-bk1` launch `disp9175` from host disposable template `e2e-u23-out-dvm` and read `DVMSECRET1c450fa6b199` on stock (`restore-stock.log`); with the patch installed (`sha256: 57efcddd...`, identical to commit `e717122c`), `qubesd` denied setting `default_dispvm` (`default_dispvm=None`) and the boot script got `Request refused` (`restore-patched.log`); reverting to stock (`c02ffb93...`) reproduced the leak (`disp2356`, `DVMSECRET1c450fa6b199`, `restore-stock-reverted.log`). Regressions passed for in-backup disposable template restoration (`restore-reg-patched.log`, `restore-reg-journal.log`, noting pre-existing 4.3.53 `KeyError: 'disp-backup-restore'` from `#1025` on subsequent dispvm spawn) and normal non-paranoid dom0 restore (`normal-restore-patched.log`). Three-arm unit tests on `main` `d6f47cb4` failed on stock, passed with the fix (`3 passed`, `0` regression delta), and failed again on revert (`f01-unit-run.log`).
- `EXP-U23-04` (`finding-04/report.md`): Live three-arm run in `u23` showed `sys-gui` (`ro`) self-tagging `backup-restore-mgmt`, creating `e2e-u23-gc`, listing `vault`, and changing `e2e-u23-rip`'s label `gray` -> `blue` on stock (`tagcheck-stock.log`), all blocked with the fix (`tagcheck-patched.log`, 5-item regression list green), and all reproducible again on revert (`tagcheck-stock-reverted.log`). Three-arm unit tests on `main` `d6f47cb4` failed on stock, passed with the fix (`5 passed`, `0` regression delta), and failed again on revert (`f04-unit-run.log`). Note for the verification lane: check the interaction with open PR `QubesOS/qubes-core-admin#1010` before submitting (`finding-04/report.md`).

## Public actions and next step

- Public posts, tracker edits, and `JUDGE-QUEUE` entries made by this lane: none (`EXP-RULES.md` rule 7 requires independent adversarial verification by a separate verifier lane first).
- Next step for the orchestrator: schedule `EXP-U23-ver` (Fable + Gemini cross-check and independent baseline reproduction) for `EXP-U23-01` and `EXP-U23-04`, and publish tracker-only record for `EXP-U23-03`.
- Private lab `u23` on `aws3`: destroyed after all logs were archived to this lane dir.

## Model attribution

- Initial setup, Hypothesis property harness (`proptest.py`), `events_probe.sh`, F01/F02/F03 source/live investigation, and F01 patch/unit tests: `anthropic/claude-opus-5-5` (15:12Z–16:22Z).
- F01 lab restore harness adaptation (`restore_nogui.py`) and F04 patch/unit tests: `ai-gateway-anthropic/claude-opus-5-5` (16:23Z–16:38Z).
- F04 live 3-arm verification, F01 Arm 1 + remaining arms launch, `finding-02`/`03`/`04` reports, `covered-clean.md`, F01 log pull + `restore-reg` journal diagnosis + `VMProperty` audit, `finding-01/report.md`, `findings.json`, `SUMMARY.md`, and lab `u23` teardown: `google/gemini-4-neon` (16:38Z–17:04Z and 17:17Z–finish, under refusal-fallback from `ai-gateway-anthropic/claude-opus-5-5`).
