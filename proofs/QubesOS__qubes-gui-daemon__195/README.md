# qubes-gui-daemon#195: with the PR, the SELinux module of the GUI daemon installs in dom0 without an error

Installing the SELinux subpackage of the GUI daemon in dom0 prints an error, and the module is not installed. That happens with the official 4.3.20 package and with a build of `main`. The PR build installs without an error, and its module is in the store.

In a qube with SELinux enforcing, the module from the PR build loads and has the same five rules as the one from `main`. Both parts ran on Qubes OS 4.3.2 on physical hardware. The full logs are [`t195.log`](t195.log) for dom0 and [`t195c.log`](t195c.log) for the qube.

Pull request: [QubesOS/qubes-gui-daemon#195](https://github.com/QubesOS/qubes-gui-daemon/pull/195), for issue [QubesOS/qubes-issues#10373](https://github.com/QubesOS/qubes-issues/issues/10373). The test used its head `987b810bc7aa8b7aa70926595a5ee96979b6880c` unchanged. Its base is `main` at `4d8c2519`.

## Result

### Installing `qubes-gui-daemon-selinux` in dom0

The command is `rpm -Uvh --oldpackage --replacepkgs` with the `qubes-gui-daemon-selinux` RPM of each build.

| RPM build | Output of `rpm -Uvh` | Module in the store |
|---|---|---|
| official 4.3.20 | error | 0 |
| `main` 4d8c251 | same error | 0 |
| PR 987b810b | no error | 1 |

The error is `Failed to resolve typeattributeset statement at .../cil:5`, followed by `semodule:  Failed!`. The last column is the output of `semodule -l | grep -c ^qubes-gui-daemon$`. The lines are in [`trace-1-dom0.txt`](trace-1-dom0.txt).

### In an enforcing Fedora 44 qube

This qube has the `qubes-misc` module. The official 4.3.20 package was not tested there.

| Check | `main` | PR |
|---|---|---|
| Module loaded | 1 | 1 |
| Rules listed by `sesearch` | 5 rules | same 5 rules |
| Xorg creates its shm file | created, 0 AVC denials | created, 0 AVC denials |

The builds are `main` at 4d8c251 and the PR head 987b810b. The `sesearch` command is `sesearch -T -s xserver_t -t qubes_var_run_t -c file`. With either module it lists these five rules ([`t195b.log`](t195b.log)):

```text
   sesearch: type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.0;
   sesearch: type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.1;
   sesearch: type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.2;
   sesearch: type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.3;
   sesearch: type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.4;
```

The shm file is `/run/qubes/shm.id.4`. Xorg ran in `xserver_t` with `shmoverride.so` preloaded. The lines are in [`trace-2-qube.txt`](trace-2-qube.txt).

## Observation outside the PR diff

In the enforcing qube, the file `/run/qubes/shm.id.4` was labeled `qubes_var_run_t`. The rules above would give `qubes_gui_shmid_t`. The label was the same with either module loaded, although `sesearch` lists the name-based transition. The PR doesn't change these rules.

## How the test was run

1. The builds are RPMs made from `rpm_spec/gui-daemon.spec.in` in containers with the Qubes R4.3 repositories: Fedora 41 for dom0 and Fedora 44 for the qube.
2. In dom0, each package was installed with `rpm -Uvh --oldpackage --replacepkgs`. That runs its `%post`, which calls `semodule ... -i`. This is part A of `t195.log`.
3. At the end the official 4.3.20 package was reinstalled: the header SHA-256 matches and `rpm -V` is clean.
4. In the qube, Fedora 44 RPMs of `qubes-gui-daemon` and of each `-selinux` package were installed into the non-persistent root. `qubes-gui-daemon` is there for `shmoverride.so`. It was installed with `--nodeps`, because `qubes-notification-daemon` isn't needed here.
5. An X server with the dummy driver was started with `runcon -t xserver_t -- /usr/bin/Xorg :4` and `LD_PRELOAD=shmoverride.so`. The wrapper in dom0 or in an interface qube preloads the library the same way.

## Environment

- Qubes OS 4.3.2 on physical hardware.
- dom0: SELinux is disabled, with `selinux-policy-targeted-41.47-1.fc41`.
- Test qube: `fedora-44-xfce` template with SELinux in `Enforcing` mode. Its policy packages are `selinux-policy-targeted-44.13` and `qubes-core-agent-selinux-4.3.48`.
- Kernel samepage merging (KSM) was off in dom0. Nothing in this test depends on timing or memory accounting.
- This run did not check the dom0 packages against the `current` and `security-testing` repositories.

## Files

- [`t195.log`](t195.log): the dom0 run, with the script [`t195.sh`](t195.sh).
- [`t195c.log`](t195c.log): the qube run, with the script [`t195c.sh`](t195c.sh).
- [`t195b.log`](t195b.log): an earlier qube run in which Xorg ran as `unconfined_t`. It holds the `sesearch` listing of both modules. Its script is [`t195b.sh`](t195b.sh).
- [`trace-1-dom0.txt`](trace-1-dom0.txt) and [`trace-2-qube.txt`](trace-2-qube.txt): the dom0 and qube parts of those logs. [`traces.md`](traces.md) holds the same parts.
- [`rpmb.sh`](rpmb.sh): the RPM build.

## Not covered

A full `sys-gui` qube that shows the windows of other qubes. The [test of QubesOS/qubes-gui-daemon#199](../QubesOS__qubes-gui-daemon__199/README.md) exercises that path, but only in dom0.

Models used: tests by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
