# EXP-U17-07: `qvm/default-dispvm.sls` and `qvm/whonix-workstation-dvm.sls` pass `groupmems -l -g qubes` directly to `cmd.run` `runas`

Both `qvm/default-dispvm.sls` (`lines 17, 34`) and `qvm/whonix-workstation-dvm.sls` (`lines 26, 49`) set `gui_user = salt['cmd.shell']('groupmems -l -g qubes')` and pass `runas: {{ gui_user }}` to `qvm-appmenus`. Because `groupmems -l` outputs all group members space-separated on one line, systems with two or more users in the `qubes` group render `runas: user  admin2` (failing Salt state application), while systems with zero members render `runas: None` (running `qvm-appmenus` as `root`).

| Field | Value |
|---|---|
| Repository | `QubesOS/qubes-mgmt-salt-dom0-virtual-machines` (`main` `e0836d5424d984fa4e3ba69509889efd44bb7dfe`) |
| Shipped R4.3.2 package | `qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41.noarch` (`qvm/default-dispvm.sls:17,34`, `qvm/whonix-workstation-dvm.sls:26,49`) |
| Boundary crossed | None (functional `dom0` Salt formula bug on multi-user or headless systems) |
| Configuration | Non-default (`qubes` group having >=2 users or 0 users) |
| Severity / proposed tag | **LOW** (`[bug:low]`) |
| Upstream disposition | `tracker-only` (code analysis functional bug with no open user report, per `qubes-devel` steer) |
| Evidence | `poc/test_finding_07.py`, `poc/before.txt`, `poc/after.txt`, `patch/0001-qvm-use-group.info-for-qubes-user-in-dvm-appmenus-st.patch` |

## Fix & Verification

`patch/0001-qvm-use-group.info-for-qubes-user-in-dvm-appmenus-st.patch` uses `salt['group.info']('qubes').get('members', [])` (the same idiom used in `pillar/qvm/sys-gui-gpu.sls` and `sys-gui-vnc.sls`) to pick `qubes_users[0]` and skips the `qvm-appmenus` `cmd.run` block when `gui_user` is empty.

- Pre-fix (`poc/before.txt`): `test_finding_07.py` FAILS (`runas='user  admin2'` on 2-user group; `runas=None` on empty group).
- Post-fix (`poc/after.txt`): `2 passed in 0.05s`, `git apply --check --whitespace=error` exit `0`.
