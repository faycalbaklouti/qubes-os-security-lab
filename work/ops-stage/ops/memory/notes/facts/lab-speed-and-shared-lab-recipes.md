---
description: "Lab facts from the EXP-U28-ver lane (14 Dec 2026): which Qubes test environment is fast, and safe recipes for shared labs"
provenance: "agent suggestion, not a user decision"
---
Observed by the EXP-U28-ver lane on 2026-12-14 (lane dir aws:/srv/qubes-lab/runs/completion-20261212/EXP-U28-ver/).

- Private nested labs on aws3/aws4 are unusable for qube-heavy work when the host load is 60-100: a lab VM gets about 3 cores, and under nested Xen every running qube burns roughly 0.6 core even when idle. Qube boots took 5-10 minutes and hit the qrexec timeout; a 212 MB template import did not finish in 40 minutes. Check `cat /proc/loadavg` first and keep at most 2-3 qubes running.
- Fast alternatives that day: the bare-metal hosts perf2bm/perf3bm for anything without network (qube start about 8 s; whole three-arm qrexec policy runs in about a minute), and the shared main lab on `aws` (`ssh dom0-raw`, host load about 4) for tests that need network: template install, backup, restore, update and dist-upgrade took about 15 minutes there.
- `qvm-template --keyring` is not used for a repo whose file names a `gpgkey`. To install a template from another release without touching dom0 config, pass a private copy of `/etc/qubes/repo-templates/qubes-templates.repo` with the `gpgkey` line changed: `qvm-template --repo-files <copy> --releasever=4.2 install <name>`.
- `qubes-dist-upgrade --template-standalone-upgrade` first shuts down every running qube except netvm/updatevm/updates-proxy targets. On a shared lab pass `--only-update <qube>` and `--keep-running <all other qube names>`, hold `/root/e2e/LOCK`, and `dnf remove qubes-dist-upgrade` afterwards (it also pulls in `xinput`; compare `rpm -qa` before and after).
- On 4.3.2 `qvm-backup` writes `qubes-<timestamp>`, not `qubes-backup-<timestamp>`; multi-part backups split at 100 MiB.
- An allowed qrexec call to a halted qube starts it: remove test policy before killing the caller qube, or the target comes back up.
- In JS eval cells, shell text inside template literals (also `String.raw`) still interpolates `${...}`; write scripts with the write tool when they need `${var%...}` or `${PIPESTATUS[0]}`.
