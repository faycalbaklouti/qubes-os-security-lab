# qubes-gui-daemon#195: optional qubes_var_run_t rules, live on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/195, head `987b810bc7aa8b7aa70926595a5ee96979b6880c` (tested unchanged), base `main` `4d8c2519`.

Installing `qubes-gui-daemon-selinux` in dom0 prints `Failed to resolve typeattributeset statement ... semodule: Failed!` and the module is not installed, with both the official 4.3.20 package and a `main` build. The PR's build installs cleanly and the module is in the store. In an SELinux-enforcing Fedora 44 qube with `qubes-misc`, the PR's module loads and has the same five `type_transition` rules as `main`'s.

| | official 4.3.20 RPM | `main` 4d8c251 RPM | PR 987b810b RPM |
|---|---|---|---|
| dom0 `rpm -Uvh qubes-gui-daemon-selinux-*` | `Failed to resolve typeattributeset statement at .../cil:5`, `semodule:  Failed!` | same | no error |
| dom0 `semodule -l \| grep -c ^qubes-gui-daemon$` | 0 | 0 | 1 |
| enforcing Fedora 44 qube: module loaded | n/a | 1 | 1 |
| same qube: `sesearch -T -s xserver_t -t qubes_var_run_t -c file` | n/a | 5 rules (`shm.id.0`..`shm.id.4` -> `qubes_gui_shmid_t`) | same 5 rules |
| same qube: Xorg in `xserver_t` with `shmoverride.so` creates `/run/qubes/shm.id.4` | n/a | created, 0 AVC denials | created, 0 AVC denials |

## Details

- dom0 (SELinux disabled, `selinux-policy-targeted-41.47-1.fc41`): each package was installed with `rpm -Uvh --oldpackage --replacepkgs`, which runs its `%post` (`semodule ... -i`). The official 4.3.20 package was reinstalled at the end (header SHA-256 match, `rpm -V` clean). `t195.log`, part A.
- Qube `e2e-l2-sel` (fedora-44-xfce, `Enforcing`, `selinux-policy-targeted-44.13`, `qubes-core-agent-selinux-4.3.48`): Fedora 44 RPMs of `qubes-gui-daemon` (for `shmoverride.so`; installed with `--nodeps` because `qubes-notification-daemon` isn't needed here) and of each `-selinux` package were installed into the qube's non-persistent root. An X server was started with `runcon -t xserver_t -- /usr/bin/Xorg :4` (dummy driver) and `LD_PRELOAD=shmoverride.so`, the way the dom0/GUI-qube wrapper preloads it. `t195c.log`. (`t195b.log` is an earlier run where Xorg ran as `unconfined_t`, kept for completeness.)
- Builds: RPMs from `rpm_spec/gui-daemon.spec.in`, Fedora 41 (dom0) and Fedora 44 (qube) containers with the Qubes R4.3 repositories.

## Observation outside the PR's diff

In the enforcing qube, `/run/qubes/shm.id.4` was labelled `qubes_var_run_t`, not `qubes_gui_shmid_t`, with either module loaded, although `sesearch` lists the name-based transition. The PR doesn't change these rules; the label was the same before and after.

## Not covered

A full `sys-gui` qube showing other qubes' windows (the GUI-domain path is exercised in QubesOS/qubes-gui-daemon#199's test only in dom0). KSM is off in this dom0. Package freshness against `current` + `security-testing` was not checked.
