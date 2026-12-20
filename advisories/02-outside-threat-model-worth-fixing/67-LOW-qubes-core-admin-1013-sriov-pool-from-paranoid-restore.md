# qubes-core-admin#1013: a backup restored in paranoid mode could give disposables a host PCI device

An attacker who controls the content of a backup could make dom0 give a host PCI device to disposables, on a system that runs the code of an open pull request for qubes-core-admin. Released Qubes OS is not affected. The backup must be restored in paranoid mode, which runs the restore in a disposable that may set features of the restored qubes but may not assign devices. With the pull request, [QubesOS/qubes-core-admin#1013](https://github.com/QubesOS/qubes-core-admin/pull/1013), one such feature makes dom0 assign a free SR-IOV virtual function (VF) to each new disposable based on a qube that carries it. The attack also needs a free VF in dom0, and [QubesOS/qubes-issues#9963](https://github.com/QubesOS/qubes-issues/issues/9963) fixed or worked around: that bug stops such disposables from being created today. Live runs showed the whole chain on a nested Qubes OS 4.3.2 system with the files of the pull request installed. There a backup restored in paranoid mode set the feature, and a new disposable of the restored disposable template started with a VF of an emulated Intel 82576 card.

| | |
|---|---|
| Severity | LOW (`sec:low`) |
| Qubes threat model | The restore disposable is untrusted, and only the proposed extension would turn its feature setting into a device assignment. Only the unmerged pull request is affected. |
| Shown | Four restores of one backup in paranoid mode on a nested Qubes OS 4.3.2 system with an emulated card, and unit tests on five source trees. Both tested the pull request at commit b4f3f4ce. |
| Not shown | A physical SR-IOV card. Preloaded disposables. A restore with the deny rule below installed. The pull request as reworked on 20 December. |
| Fix | None in the pull request yet. This audit [asked on the pull request][comment] who should be allowed to set the feature, and ben-grande [suggested][reply] developer documentation for paranoid mode. Zrubi, who wrote the pull request, [reworked it][rework] on 20 December and wrote that this point is "Not addressed in this update". |
| Proof | [Live restores and unit tests][proof-1013], [verification pass and the checks of this page][proof-ver] |

## Who is affected

Nobody is affected on released Qubes OS, because the `sriov-pool` extension exists only in the pull request. On a system that runs that code, the attack needs all of the following:

- dom0 has a free VF of a device type whose PCI vendor and device ID the backup names.
- [QubesOS/qubes-issues#9963](https://github.com/QubesOS/qubes-issues/issues/9963) is fixed, or its workaround is applied in dom0. Today that bug stops the creation of every disposable based on a disposable template that was restored in paranoid mode, with `KeyError: 'disp-backup-restore'`. The workaround replaces the tag `created-by-disp-backup-restore` of the restored disposable template with `created-by-dom0`. The open [QubesOS/qubes-core-admin#1025](https://github.com/QubesOS/qubes-core-admin/pull/1025) fixes the bug.
- The user creates a disposable based on the restored disposable template.

Such a disposable would then hold a device that the user never assigned. A VF of a network card would be a network interface outside the disposable's net qube and firewall.

## Am I affected?

Open a terminal in dom0 and run:

```bash
ls /usr/lib/python3*/site-packages/qubes/ext/sriov.py; echo "exit=$?"
ls -d /usr/lib/python3*/site-packages/qubes/ext; echo "exit=$?"
```

Only a dom0 that runs a build of the pull request has the file `sriov.py`. Without it, the first command prints `No such file or directory` and exit status 2. The second prints the directory that would hold the file, and exit status 0. That pair means not affected. With any other output, for example an error from the second command, the result is unknown.

On a dom0 that has the file, list the qubes that carry the feature:

```bash
for q in $(qvm-ls --raw-list); do
  v=$(qvm-features "$q" sriov-pool) && echo "$q sriov-pool=$v"
done
```

Each qube with the feature prints one line, and a qube without it prints nothing. If `qvm-features` prints an error for a qube, the result for that qube is unknown. All of these commands were run on a Qubes OS 4.3.2 test system without the pull request: [log][self-check].

## Workaround

On a system with the pull request, a policy rule can stop the restore disposable from setting the feature. Add this line, as root in dom0, to a policy file that sorts before `85-admin-backup-restore.policy`. `/etc/qubes/policy.d/30-user.policy` is such a file. Create it if it doesn't exist.

```text
admin.vm.feature.Set +sriov-pool @tag:backup-restore-mgmt @anyvm deny
```

The qrexec policy parser of Qubes OS 4.3.2 evaluated the shipped restore policy with this line placed before it. It denied `sriov-pool` for the restore disposable. Other settings stayed allowed, such as the feature `menu-items` and the property `template_for_dispvms`: [log][policy-check]. This was a parser check. No restore ran with the rule installed. From its code, `qvm-backup-restore` then logs the refused call as an error and goes on without the feature ([source](https://github.com/QubesOS/qubes-core-admin-client/blob/57a4b6c6baff05217abf071452da141e5a800f33/qubesadmin/backup/restore.py#L2143-L2148)).

Without the rule, run the loop above after every paranoid restore, before you create disposables based on restored qubes. Remove a value that you didn't set:

```bash
qvm-features --unset <QUBE_NAME> sriov-pool
```

Replace `<QUBE_NAME>`, without the angle brackets, with the name of the qube.

## Check the workaround

Ask for the feature of one qube and print the exit status:

```bash
qvm-features <QUBE_NAME> sriov-pool; echo "exit=$?"
```

`exit=1` with nothing before it means that the feature is not set. A value followed by `exit=0` means that it is still set. An error message means that the check failed and says nothing about the feature.

To check the policy rule, run `policy-deny-rule-check.py` from the [proof folder][proof-ver] as root in dom0. The script reads the policy and changes nothing, but read it before you copy it to dom0. With the rule installed, look for the line that starts with `installed policy` and names the feature. It should say `AccessDenied: denied by policy`. On the test system, which has no such rule, that line said `AllowResolution`.

## Fix

The pull request needs a rule for who may change `sriov-pool`. On 15 December 2026 this audit [asked on the pull request][comment] whether setting the feature should need the same permission as assigning a PCI device. ben-grande [replied][reply] that paranoid mode should get developer documentation. That documentation would establish "some threat modelling (what does it actually protect)" and set rules for code that works with that mode. He asked to wait for marmarek's input.

On 20 December Zrubi, the author of the pull request, [reworked it][rework] so that it changes no core code, and kept it for disposables only. On this point Zrubi wrote: "Not addressed in this update. The feature is read from the template when a disposable is created, so a restored template can carry it, as described." Zrubi will add a rule if the maintainers choose one. This audit hasn't tested the reworked code.

Three places could hold such a rule:

- The extension. In the live runs and in the unit tests, a check that accepts changes only from dom0 made qubesd refuse the call of the restore disposable. A new disposable of the restored disposable template then got no PCI device, and dom0 could still set the feature. That check, [`dom0-only-check.diff`][dom0-check], is a test aid. The check would also refuse a management qube that is allowed to assign devices. qubes-core-admin already limits the `created-by-` tags to dom0 in this way, in [`qubes/ext/admin.py`](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/ext/admin.py#L73-L87).
- The restore policy. The shipped `85-admin-backup-restore.policy` could carry a deny rule like the one above. That would close the path for restored backups without new code. Only the parser check above covers it.
- Device assignment. On the pull request, [marmarek](https://github.com/QubesOS/qubes-core-admin/pull/1013#issuecomment-7618930814) asked whether the feature should work for non-disposables too, and [ben-grande](https://github.com/QubesOS/qubes-core-admin/pull/1013#issuecomment-7638180267) asked for one implementation that covers both from the start. Neither comment is about who may set the feature. If VF pools became part of device assignment, the existing device rules would apply to them, and the restore policy already denies the device calls. Nobody tested this.

[The earlier advisory on paranoid restore](02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md) covers the same restore policy and its other limits.

[proof-1013]: ../../proofs/QubesOS__qubes-core-admin__1013__sriov-pool-paranoid-restore/README.md
[proof-ver]: ../../proofs/QubesOS__qubes-core-admin__1013__sriov-pool-paranoid-restore/verification-pass/README.md
[self-check]: ../../proofs/QubesOS__qubes-core-admin__1013__sriov-pool-paranoid-restore/verification-pass/self-check-on-test-dom0.log
[policy-check]: ../../proofs/QubesOS__qubes-core-admin__1013__sriov-pool-paranoid-restore/verification-pass/policy-deny-rule-check.log
[dom0-check]: ../../proofs/QubesOS__qubes-core-admin__1013__sriov-pool-paranoid-restore/dom0-only-check.diff
[comment]: https://github.com/QubesOS/qubes-core-admin/pull/1013#issuecomment-7731236730
[reply]: https://github.com/QubesOS/qubes-core-admin/pull/1013#issuecomment-7734668272
[rework]: https://github.com/QubesOS/qubes-core-admin/pull/1013#issuecomment-7881945837

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification by Claude Opus 5.5, GPT 6.3 Astra and Claude Fable 5.2, live tests by Claude Fable 5.2 and Claude Opus 5.5, self-check and policy check by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5, Claude Fable 5.2 and Claude Fable 5.1.

Written with AI assistance.
