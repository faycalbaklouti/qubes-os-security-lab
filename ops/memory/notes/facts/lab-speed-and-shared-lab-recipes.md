---
description: "Lab facts: which Qubes test hosts are reachable and where nested labs run now (state 18 Dec 2026: aws3/aws4/e2e1 gone, private labs on `aws`, capacity check path), which environment is fast, and safe recipes for shared labs (EXP-U28-ver, 14 Dec)"
provenance: "agent suggestion, not a user decision"
---
State on 2026-12-18 ~03:2xZ, checked from aws2 by the orchestrator (it replaces the host names in the 14 Dec bullets below):

- aws3, aws4 and e2e1 time out over ssh (the second AWS account, whose key has been refused since 2026-12-15 ~19:59Z). Their standing nested labs (`aws3-lab-dom0`, `aws4-lab-dom0`, `e2e1-lab2-dom0`, `e2e1-lab3-dom0`) and the `ssh dom0` shortcut are gone with them. From aws2, `aws`, perf2bm, perf3bm and amd1bm answer.
- Private nested labs now run on the lab host `aws`: /dev/kvm present, kvm nested=Y, 32 vCPU, 123 GB RAM. A lane boots its own VM under /srv/e2e/<name>/ with /srv/qubes-lab/scripts/install-qubes-vm.sh, boot-qubes-vm.sh and prep-qubes-iso.sh, or as a qcow2 overlay on a stopped stock disk that an earlier lane left under /srv/e2e/ (the 17 Dec R4.4 lanes did both). No shared nested lab was running there on 18 Dec. `aws` also holds the lane dirs, the tracker checkout and the JUDGE-QUEUE, so heavy jobs there must pass the capacity check first.
- Capacity check: /srv/e2e/scripts on `aws` is empty since the 16 Dec lab-host move. Run the tracker copy, `sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh <GB needed>`, and go ahead only on `CAPACITY OK` (it ran fine on 18 Dec: `private_labs=0/5 load=4.18/24`). Its defaults are at most nproc/6 private labs, a load limit of 3/4 of nproc and a 20 GB memory reserve.
- briefs/REMOTE-LANE-HEADER.md's lab lines were rewritten to match this on 18 Dec. A running `virtgpu-*` VM on `aws` was taken to be the GV project's, not ours: leave it alone.

Observed by the EXP-U28-ver lane on 2026-12-14 (lane dir aws:/srv/qubes-lab/runs/completion-20261212/EXP-U28-ver/).

- Private nested labs on aws3/aws4 are unusable for qube-heavy work when the host load is 60-100: a lab VM gets about 3 cores, and under nested Xen every running qube burns roughly 0.6 core even when idle. Qube boots took 5-10 minutes and hit the qrexec timeout; a 212 MB template import did not finish in 40 minutes. Check `cat /proc/loadavg` first and keep at most 2-3 qubes running.
- Fast alternatives that day: the bare-metal hosts perf2bm/perf3bm for anything without network (qube start about 8 s; whole three-arm qrexec policy runs in about a minute), and the shared main lab on `aws` (`ssh dom0-raw`, host load about 4) for tests that need network: template install, backup, restore, update and dist-upgrade took about 15 minutes there.
- `qvm-template --keyring` is not used for a repo whose file names a `gpgkey`. To install a template from another release without touching dom0 config, pass a private copy of `/etc/qubes/repo-templates/qubes-templates.repo` with the `gpgkey` line changed: `qvm-template --repo-files <copy> --releasever=4.2 install <name>`.
- `qubes-dist-upgrade --template-standalone-upgrade` first shuts down every running qube except netvm/updatevm/updates-proxy targets. On a shared lab pass `--only-update <qube>` and `--keep-running <all other qube names>`, hold `/root/e2e/LOCK`, and `dnf remove qubes-dist-upgrade` afterwards (it also pulls in `xinput`; compare `rpm -qa` before and after).
- On 4.3.2 `qvm-backup` writes `qubes-<timestamp>`, not `qubes-backup-<timestamp>`; multi-part backups split at 100 MiB.
- An allowed qrexec call to a halted qube starts it: remove test policy before killing the caller qube, or the target comes back up.
- In JS eval cells, shell text inside template literals (also `String.raw`) still interpolates `${...}`; write scripts with the write tool when they need `${var%...}` or `${PIPESTATUS[0]}`.
