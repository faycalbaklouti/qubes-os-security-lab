# sys-gui keeps global Admin API write access after its permissions are lowered

An attacker who controls the GUI domain can still create qubes and change global properties in dom0 after the user lowers the domain's global permissions to read-only. This affects `sys-gui` and its variants. The boundary is the Admin API policy in dom0, which the user restricted in pillar. The precondition is the opt-in GUI domain, set up with the shipped pillar and then lowered to `ro`, or with the pillar key removed. A test on Qubes OS 4.3.2 with the stock package showed this: Salt reported success after the change to `ro`, but `sys-gui` created a qube in dom0 and changed a global property. With `ro` in pillar before the first setup, the same call is refused.

The documented removal leaves the same policy in dom0. A qube created later under the name `sys-gui` gets it, as shown in two labs ([section below](#the-documented-revert-leaves-the-policy-behind)).

If you use a GUI domain and changed its permissions after the first setup, run the check under "Am I affected?". Until a release has the fix, use the workaround.

| | |
|---|---|
| **Classification** | Folder `02`, LOW (`sec:low`): the GUI domain is opt-in, few setups lower the permission later, and the attacker first needs control of the GUI domain, which already shows and controls the windows of the qubes it displays. |
| **Affected version** | Qubes OS 4.3.2 with `qubes-mgmt-salt-dom0-virtual-machines` 4.3.19-1, tested. A build of upstream `main` (4.4.0, `e0836d54`) behaves the same. Other releases were not tested. |
| **How it was proven** | Live on three private Qubes OS 4.3.2 systems in KVM: the finder's, the verifier's and a third testing five packages. |
| **Verified fix** | One commit in the Salt formula, tested as RPMs for `main` and `release4.3`. The revert gap has a tested workaround and no fix. |
| **Upstream** | Issue [QubesOS/qubes-issues#11416][i11416] and pull request [QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102][pr102], both open on 16 December 2026, with no review yet. |

See the [fix tests][proof] and [revert tests][revert] for scripts and logs, and the [audit notes][notes] for the other findings.

## Impact

The GUI domain's Salt formula grants Admin API rights through qrexec policy include files in dom0. The `admin-global-permissions` pillar key selects the global write or read include file. The shipped pillar says `rwx`. The [GUI domain page][page9] says that this "can be adjusted to `ro`" in pillar. The state adds the current lines without removing the old ones. After a change from `rwx` to `ro`, the state run succeeds and both sets of lines stay. The `rwx` lines keep allowing the global write services, 22 of them in the default policy ([test record][proof]).

The same happens when the key is removed from pillar, which is the limited `sys-gui` that a maintainer described in [a comment on QubesOS/qubes-issues#11323][c11323].

In the tests, `sys-gui` created a qube in dom0 and changed the global property `stats_interval`. The policy also allowed changing `updatevm` and `default_netvm`. The [verifier][ver] checked only the policy decisions for those two.

| Package | `sys-gui` lines left in `admin-global-rwx` after `rwx` to `ro` | Create a qube from `sys-gui` | Set a global property |
|---|---|---|---|
| 4.3.19-1, the package in the Qubes OS 4.3 repository | 3 | works | works |
| `main` (4.4.0) | 3 | works | works |
| `main` with the fix | 0 | `Request refused` | `Request refused` |
| `release4.3` with the fix (4.3.19) | 0 | `Request refused` | `Request refused` |

## Am I affected?

In dom0, for `sys-gui`:

```sh
grep admin-global-permissions /srv/pillar/base/qvm/sys-gui.sls
grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
```

You are affected if the pillar doesn't say `rwx`, but `admin-global-rwx` still lists the qube. If the key is gone, lines in `admin-global-ro` still give global read access. For the variants, use `sys-gui-gpu` or `sys-gui-vnc`, with their pillar files in the same directory. In the test, after the change to `ro`, the second command printed:

```text
/etc/qubes/policy.d/include/admin-global-rwx:11:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:12:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:13:sys-gui sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:14:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:15:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:16:sys-gui sys-gui allow target=dom0
```

## Workaround

Delete the qube's lines from `admin-global-rwx`:

```sh
sudo sed -i '/^sys-gui /d' /etc/qubes/policy.d/include/admin-global-rwx
```

If you removed `admin-global-permissions` from pillar, run the same command on `admin-global-ro` too. The space after the name keeps the lines of the GPU and VNC variants. For a variant, put its name in the pattern.

Both labs ran the command on `admin-global-rwx` and reapplied the state with `ro`. The lines stayed gone, and the write calls from `sys-gui` were refused ([revert record][revert], arm P2). Removing the lines from both files was tested only with the fix, not by hand.

## Verify the fix

Run the second command of "Am I affected?" again. No line in `admin-global-rwx` starts with `sys-gui`. To test the qube itself, run step 3 of [the issue][i11416]. It should print `Request refused`. If it doesn't, it creates a qube named `test`, which you can remove with `qvm-remove test`.

## Fix state

[QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102][pr102] changes `qvm/template-gui.jinja`, the macro behind `sys-gui` and its variants. The fixed state adds the lines for the configured permission and removes the qube's lines for the other one. It removes only lines in the exact form it writes, whoever added them. With no key, another value or the pillar top disabled, both sets go. After updating, reapply the state with its pillar top enabled, so that it reads the configured value and removes the stale lines.

Five packages were tested on one Qubes OS 4.3.2 system: the stock package, a build of the main branch, the fix on it, the fix reverted, and the fix on the 4.3 branch. All 15 checks pass with the fix, including a new `rwx` setup, unchanged runs, other lines in the files, and the revert followed by a new setup with `ro`. Without it, 11 of 15 fail ([test record][proof]).

## The documented revert leaves the policy behind

The ["Reverting sys-gui" steps][page178] point the qubes back to dom0 for their GUI and remove the GUI domain. They leave `50-gui-sys-gui.policy` and the domain's lines in the include files. A qube created later with the name `sys-gui` gets all of it. In both labs, a plain app qube created with `qvm-create` under that name after the revert created a qube in dom0, and in the verifier's lab it also changed `stats_interval` ([revert record][revert]). The pull request doesn't change this. It makes a new setup through the formula follow pillar, but a qube created by hand never runs the formula.

This requires reusing the old name, manually or through another tool. A qube restored from a backup under that name was not tested. It probably gets the same rights, because the policy matches by name. This part has not been sent upstream.

To clean up after the revert, both labs ran these commands. Each Admin API call that they then tried from a later qube with that name was refused:

```sh
sudo rm -f /etc/qubes/policy.d/50-gui-sys-gui.policy
sudo sed -i '/^sys-gui /d' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro /etc/qubes/policy.d/include/admin-local-rwx
```

## Technical details

| What happens | Source |
|---|---|
| The state adds the lines for `ro` or for `rwx`, and nothing removes the other set | `template-gui.jinja`, [lines 63-83][jinja] |
| The GUI domain page says the permissions "can be adjusted to `ro`" | `gui-domain.rst`, [line 9][page9] |
| The revert restores dom0 as the GUI domain and removes `sys-gui` | `gui-domain.rst`, [lines 178-205][page178] |

## What was not tested

- The GPU and VNC variants were only rendered with `state.show_sls`, not set up. They use the same macro.
- The part of the formula that runs inside the qube, and a login to the `sys-gui` session.
- A Qubes OS 4.4 system. The `main` package was installed on 4.3.2.
- A qube restored from a backup under the name of a removed GUI domain.

[i11416]: https://github.com/QubesOS/qubes-issues/issues/11416
[pr102]: https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/102
[c11323]: https://github.com/QubesOS/qubes-issues/issues/11323#issuecomment-7331052918
[proof]: ../../proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/README.md
[revert]: ../../proofs/QubesOS__qubes-doc__gui-domain-revert-leaves-policy/README.md
[ver]: ../../proofs/QubesOS__qubes-doc__recipe-verification-runs/README.md
[notes]: ../../docs/audits/exp-u51-2026-12-14.md
[jinja]: https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/blob/e0836d5424d984fa4e3ba69509889efd44bb7dfe/qvm/template-gui.jinja#L63-L83
[page9]: https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/user/advanced-topics/gui-domain.rst#L9
[page178]: https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/user/advanced-topics/gui-domain.rst#L178-L205

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Claude Fable 5.2, patch by Claude Fable 5.2, review of the patch by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Opus 5.5, review of this text by GPT 6.3 Astra.

Written with AI assistance.
