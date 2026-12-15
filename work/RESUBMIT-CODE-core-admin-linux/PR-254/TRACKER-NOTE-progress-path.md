# qubes-dom0-update: the progress download path ignores repository options (tracker note, not submitted)

Found while answering a review point on QubesOS/qubes-core-admin-linux#254. Non-security, found by reading the code,
not reported by a user, so it stays in the tracker (user decision of 14 Dec; marmarek on qubes-devel, msg06016).

What happens: when qubes-dom0-update runs with `--just-print-progress` and the UpdateVM's template has 4.4 agent
packages, it downloads through `qubes-vm-update --targets <UpdateVM> ... --download-only` (qubes-dom0-update,
lines 363-386 on main f2120f6 and 2532b67). That call doesn't get `UPDATEVM_OPTS`, so `--enablerepo`,
`--disablerepo` and the other dnf options given to qubes-dom0-update don't reach the UpdateVM's dnf. The other
path, `qubes-download-dom0-updates.sh`, gets them (line 396).

Who meets it: only someone who runs `qubes-dom0-update --just-print-progress` with repository options by hand.
vmupdate's dom0 step calls `qubes-dom0-update -y` with `--just-print-progress` and `--silent` at most
(`vmupdate/update_manager.py`), and the updater GUI goes through qubes-vm-update, so neither passes such options.

Evidence tier: code reading only; not run (the lab has R4.3.2 templates, whose agent is 4.3, so the progress path is
not taken there).
