# EXP-U72 lane notes

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-17T01:58Z

No repository was edited in this lane, so no `references/repos/<repo>.md` guide was needed before a first edit. The
fuzz harness lives outside the audited tree (a separate `fuzz/` crate next to a snapshot of qubes-rpm-oxide 0.2.9).

## Hosts (checked 01:57Z)

- aws (lab host, rebuilt 16 Dec): answers, 32 vCPU, `/dev/kvm`, KSM off at L0 (`/sys/kernel/mm/ksm/run` = 0), boot_id
  `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`. `/srv/e2e/scripts/lab-capacity.sh` does not exist there (the directory is
  empty), so capacity was checked by hand before each start: 02:15Z load 16.7/32, 106 GiB RAM available, 408 GB disk
  free, no other QEMU.
- aws3, aws4, e2e1: ssh times out.
- perf2bm (boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`) and perf3bm: up, `xen-hypervisor-4.19.6-7`. Used only for
  read-only queries (package list, keys, repo files, dnf configuration); nothing was changed there, no lock taken.
  This lane runs no Xen-specific test, so the Xen update hold does not apply.

## Lab bring-up decisions

- Private lab installed from the signed R4.3.2 ISO (sha256 `13bc750b...6776`, good signature from the Release 4.3
  key `F3FA3F99...7F3FADA4`, itself certified by the Master Signing Key `DDFA1A3E36879494`).
- The kickstart's `%addon org_qubes_os_initial_setup` section was not applied by initial setup; the options were set by
  hand on the setup screen over QMP: fedora-44-xfce only, sys-net, disposable sys-firewall (R4.3 default), default
  application qubes; no Debian or Whonix template, no sys-usb (the lab has no USB controller), no preloaded disposables
  (memory). Lab-only settings: no Whonix (Tor does not work behind QEMU's user network).
- The first install attempt stopped at a LUKS passphrase prompt on the serial console although the kickstart asked for
  no encryption; reinstalled with `--encrypted --passphrase` and a lab-only keyfile in the initramfs.
- Initial setup stopped at "Installing TemplateVM fedora-44-xfce" (02:34Z to 03:08Z: no disk I/O for minutes, about
  1.4 CPUs of idle load). Initial setup also holds back every getty, so no shell existed. The lab was reset at 03:09Z
  and booted once with `systemd.mask=initial-setup.service` (typed into the GRUB editor over QMP); the hvc1 root
  shell answered 41 s later.

- Finished by hand (lab-only, logged in dom0 `/root/exp-u72/labfix.log`): `initial-setup` masked,
  `default_template fedora-44-xfce`, sys-net (HVM, e1000e at 00:03.0 passed through with `no-strict-reset`, netvm
  none), sys-firewall (AppVM, not disposable), `default_netvm`, `clockvm`, `updatevm`, `qrexec_timeout` 600 for the
  system qubes and as the global default. No default-dvm, no application qubes (not needed for these tests).
- `qvm-run --pass-io` with the console TTY as stdin waits for stdin to close; the hvc1 runner now gives every
  command `/dev/null` as stdin (qubes-dom0-update does the same).
- SSH over the `dom0-ssh` virtio-serial port failed with "timed out during banner exchange" (the one-port problem
  LABMUX describes); all dom0 access went over hvc1.
- 03:50:58Z another session on aws ran `podman rmi -f localhost/kbuild-fc41 registry.fedoraproject.org/fedora:41`;
  `-f` also removed my running fuzz container `exp-u72-fuzz` (journal: `container remove 856dd714... name=exp-u72-fuzz`
  at 03:51:09Z). The campaign had run about 3,875 s with 8 worker processes (the last status lines of the three targets show 3,848
to 3,875 s). Data on the host volume survived; the campaign was resumed
  at 03:55:30Z for 7,000 s from the saved corpora, in a container started from my own committed image
  (`localhost/exp-u72-fuzz-base:1`, same rpm and rpm-sequoia builds). For the orchestrator: `podman rmi -f` on a
  shared base image removes other lanes' containers.
- Minor, not reported: `qvm-template install --skip-start` run as root logs a PermissionError from
  `qvm-appmenus --set-default-whitelist` (it runs as `user` against root's 0700 temp directory); the menu-item
  features are set before that step, and without `--skip-start` the step is skipped.

## Harness notes

- Fuzz container on aws: Fedora 41 with dom0's rpm 4.20.1-1.fc41 and rpm-sequoia 1.7.0-5.fc41 (same builds as
  dom0), rustc 1.102.0-nightly (09a4ad6b6 2026-12-16), cargo-fuzz 0.13.2. Built with `RUSTFLAGS=--cap-lints=warn`
  because today's nightly reports `u32::max_value` as deprecated and the crates deny warnings; lint capping does not
  change generated code.
- Key database for the harness: Fedora 41 primary (`e99d6ad1`) and Qubes OS Release 4.3 (`7f3fada4`), the keys of the
  repositories enabled by default.
- Controls: unmodified seeds give 8 accepted outputs out of 9 inputs (the Fedora 33 `lua` package, whose key is not
  in the database, is rejected); the oracle passes all 8; a copy with one payload byte flipped is flagged
  (`output_passes_rpmkeys=False`, `binary_output_identical=False`).
- LeakSanitizer reports about 2.6 KB in 9 allocations per verified package, allocated inside `librpm_sequoia` on the
  verification path; rpmcanon is one process per package, so this is harmless; fuzzing runs with leak detection off.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-17T04:51Z (again after the context compaction)
