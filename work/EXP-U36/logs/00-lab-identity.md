# EXP-U36 lab record

| Item | Value |
|---|---|
| Lab | private nested lab `u36` on aws4 (QEMU/KVM, 8 vCPU, 16 GiB), an overlay of the read-only EXP-U34 base `/srv/e2e/base/base-r44dev-20261214.qcow2` |
| Evidence tier | nested Qubes lab, KSM on at L0 (`mem-merge=on`; `/sys/kernel/mm/ksm/run` is 1 on aws4, 0 in the lab dom0). No timing or memory-accounting claim is made from this lab. |
| aws4 boot_id | f5499e3c-8777-430a-b19c-e05bdad32330 |
| Lab dom0 boot_id | dd0eb0cf-7552-4e84-ad92-4d162043bd03 (booted 2026-12-14 17:06Z) |
| Release | Qubes release 4.4.1 (Rdevel) |
| dom0 packages | qubes-core-dom0-4.4.1-1.96.fc41, qubes-core-dom0-linux-4.4.1-1.30.fc41, qubes-core-qrexec-dom0-4.4.2-1.23.fc41, python3-qubesadmin-4.4.3-1.64.fc41, qubes-gui-daemon-4.4.0-1.14.fc41, qubes-core-admin-addon-whonix-4.4.0-1.4.fc41, qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41, qubes-mgmt-salt-dom0-virtual-machines-4.4.0-1.9.fc41, qubes-db-dom0-4.3.4-1.13.fc41, libvirt 12.8.0-2.6.fc41 |
| Xen, kernel | xen-hypervisor-4.22.0-1.18.fc41 (xl info: 4.22.0), dom0 kernel 6.18.66-2.qubes.33.fc41, default VM kernel 6.18.66-2.33.fc41 |
| qubes-core-admin commit | the installed Python files are byte-identical to upstream `main` at e4f81ba169bc (16 of 16 scope files, sha1 compared with `git show`; `lab/match-commit.sh`). The package changelog ends at 0958ccbc. |
| Upstream head read | qubes-core-admin `main` a9419362d5b9 (14 Dec 2026 13:21Z), 5 commits after e4f81ba1: only `qubes/vm/qubesvm.py` differs in the scope files (54618967 "Fix _check_reboot_counter name"). `release4.3` d092db8bd99f. |
| Whonix add-on | installed `qubeswhonix/__init__.py` is byte-identical to upstream `main` cc2b3689 (4.4.0) |
| Other heads | qubes-core-agent-linux `main` 573c5c057134, `release4.3` e1cf5585c031; qubes-linux-utils `main` 3272160ced6a; qubes-core-admin-client `main` 38dc70db332f; qubes-core-qrexec `main` af105736920a |
| Templates | fedora-44-xfce, debian-13-xfce, whonix-gateway-18, whonix-workstation-18 |
