# Handover for QubesOS/qubes-core-admin-linux#250 (from RESUBMIT-CODE-core-admin-linux-w2)

For the lane that revises #250 (RESUBMIT-CODE-core-admin-linux). Facts only; each says how it was obtained.

## 1. Real update feeds (measured, counts only)
The agent from main 2532b67 (`vmupdate/agent`, unchanged) ran `entrypoint.py --log DEBUG` as root in containers on aws2 (KSM on there, so no timing or memory numbers are taken from these runs). Its stderr progress lines were counted.

| Upgrade | Packages, download | Progress values on stderr | Distinct whole percents |
|---|---|---|---|
| Fedora 44, dnf5 (firefox, git-core, vim-enhanced and deps installed from the release repo only, then the agent's upgrade) | 146 packages, 291.19 MiB | 7,636 (0.01 ... 100.00) | 101 |
| Debian 13.0 image of Aug 2025, apt (base image plus python3-apt) | 32 packages, 15.24 MiB | 168 | 70 |

The Fedora run's exit code 24 comes from the Qubes post-install step (`/etc/qubes-rpc/qubes.PostInstall` doesn't exist in a container), after all packages were installed. Raw files: `feeds/fedora44-stderr.txt`, `feeds/fedora44-stdout.txt`, `feeds/debian13-stderr.txt`, `feeds/debian13-stdout.txt`, script `feeds/run-agent2.sh`.

## 2. Lines the GUI reads (computed from main's code, not measured)
On main, `feeding()` calls `set_description()` and, for an updating message, `update()`; both call `TerminalMultiBar.print()`, which prints every bar. So each progress message of any qube prints 2 x N lines for N qubes, and N qubes with V values each print about 2 x N^2 x V lines. With the Fedora feed (V = 7,636): N = 2: 61,088; N = 4: 244,352; N = 8: 977,408 lines. With whole-percent printing of the changed bar only: at most N x 101 updating lines plus status lines. A replay of the feed through both versions of the code would turn these into measured numbers.

## 3. Whole percents are all the GUI uses (read from the GUI code)
`qui/updater/progress_page.py` `handle_err_line()` (qubes-desktop-linux-manager main 61f1abe; the 4.3 package installed on perf2bm, 4.3.26, has the same function): `progress = int(float(info))` for the row, and the total is the mean of the rows' integer progress. So printing fractional values changes nothing on screen; with the Fedora feed it would make the GUI parse about 76 times more lines (7,636 / 101) for the same rows.

## 4. The GUI total at the end (read from the GUI code)
`update_selected()` calls `GLib.idle_add(self.set_total_progress, 100)` after `do_update_selected()` returns, that is after `qubes-vm-update` exited and both readers finished; `perform_update()` sets "Update finished" after that. A `done` line sets the row to 100 but does not recompute the total, on main and with the PR alike. So the total ends at 100 in both; during the run it can lag until another qube's next updating line.

## 5. dom0 compatibility
python3-qubesadmin-4.3.36 in the 4.3 dom0s has no `qubesadmin.utils.shutdown`, which main 2532b67 imports (that lane already loads core-admin-client main on PYTHONPATH for this).
