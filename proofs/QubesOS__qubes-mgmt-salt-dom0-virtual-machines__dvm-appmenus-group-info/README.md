# Disposable template states: the runas user taken from the qubes group (tracker only)

Two Salt states for disposable templates choose the wrong command user when the qubes group has zero or multiple members. The states are `qvm/default-dispvm.sls` and `qvm/whonix-workstation-dvm.sls` of `QubesOS/qubes-mgmt-salt-dom0-virtual-machines`. They run `qvm-appmenus` as the members of the `qubes` group, read with `group.info`. With two members, both names end up in one `runas` value. With no member, `runas` is `None`. A default install has one member, and then both states render `runas: 'user'`. `fix.patch` takes the first member and leaves the command out when there is none.

Code inspection found it. No user has reported it, so it stays in this tracker as `[bug:low]` and was not sent upstream. No security impact is claimed.

## Result

The render test fills in the members of the group and renders both states on upstream `main` at `e0836d5424d984fa4e3ba69509889efd44bb7dfe` (`e0836d54`) and with `fix.patch`. Both states gave the same results.

| Members of `qubes` | Stock `e0836d54` | With `fix.patch` |
|---|---|---|
| `["user", "admin2"]` | `runas: 'user  admin2'` | `runas: 'user'` |
| `[]` | `runas: None` | the `cmd.run` block is left out (`[]`) |
| `["user"]`, the default | `runas: 'user'`, by reading the template | `runas: 'user'` |

`'user  admin2'` is not a user name, so that state can't run the command as intended. With `runas: None`, Salt would run `qvm-appmenus` as root. Both states were rendered but not applied.

On `main` both new tests fail ([before-render.txt](before-render.txt)). With the fix, both states render as the table shows ([after-render-verify.txt](after-render-verify.txt)):

```text
AFTER qvm/default-dispvm.sls 2-users: {'runas': 'user'} 1-user: {'runas': 'user'} 0-users: []
AFTER qvm/whonix-workstation-dvm.sls 2-users: {'runas': 'user'} 1-user: {'runas': 'user'} 0-users: []
```

## How it was checked

- The render test ran with pytest 9.2.0 and Python 3.12.3 on a Linux host, as `before-render.txt` shows. The after file has no environment line.
- `fix.patch` applies cleanly to `main` (`git apply --check`).
- On a live R4.3.2 dom0, `qubesctl --dom0-only group.info qubes` reported `members: ['user']`. That dom0 ran in a KVM virtual machine, `boot_id=24496f04-737e-4e14-9bc8-e8e71ace04e5`, with KSM on in the host. Nothing here depends on timing or memory. The output of this check is not in this folder.

## Files

- [before-render.txt](before-render.txt): the two new tests on `main`
- [after-render-verify.txt](after-render-verify.txt): both states rendered with the fix, for two, one and no members
- [fix.patch](fix.patch): the fix

Written with AI assistance: AI agents ran these tests, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
