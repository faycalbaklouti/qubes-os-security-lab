# qubes-doc: the RPC policy example is shown under a file name that matches no service

`user/advanced-topics/rpc-policy.rst` shows its example as `/etc/qubes-rpc/policy/qubes.FileCopy`. The service that `qvm-copy` and `qvm-move` call is `qubes.Filecopy`, and service names are case-sensitive. A file with the page's name applies to no request, so on Qubes OS 4.3.2 none of the example's allow and deny rules take effect and every copy still gets the default prompt. Checked on bare metal against qubes-doc `main` at `43dfee9c` (9 Dec 2026).

## Kind and where it goes

This is a documentation bug, not a security item. The default for `qubes.Filecopy` is `ask`, so a reader who copies the example gets the normal prompt where the page promises an allow or a deny. Nothing is copied without the user confirming it.

Nobody has reported it on qubes-issues. Qubes maintainers asked that problems found by analysis stay out of their queue unless a user has reported them, so this record and the patch stay in this tracker and no pull request is opened.

## Environment

- Qubes OS 4.3.2 on bare metal, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, KSM off.
- Three throwaway app qubes on `fedora-44-xfce`: `e2e-doc-w1` and `e2e-doc-w2` carry a tag, `e2e-doc-other` does not.
- The host is shared, so the tag is `docwork` instead of the page's `work`, and the R4.1+ rules go into `29-e2e-doc.policy`. The run held the host's lock while it changed `/etc/qubes-rpc/policy`.
- Decisions come from `scripts/pol.py`, which loads the policy the way `qrexec-policy-daemon` does and executes nothing. Real `qvm-copy-to-vm` calls were made where the decision is allow or deny.

## Result (`logs/f04-filecopy.txt`)

Requests for `qubes.Filecopy`, the service the tools call:

| Request | page says | page's file as written | patched page (R4.1+ rules) | page's file again | name corrected only |
|---|---|---|---|---|---|
| tagged to tagged | allow | ASK, `90-default.policy:31` | ALLOW, file arrived | ASK | ALLOW, file arrived |
| tagged to untagged | deny | ASK | DENY, `Request refused` | ASK | DENY, `Request refused` |
| untagged to tagged | deny | ASK | DENY, `Request refused` | ASK | DENY |
| tagged, no target given | ask, tagged qubes offered | ASK, every qube offered | ASK, only the other tagged qube offered | ASK, every qube offered | ASK, only the other tagged qube offered |

The page's file is read, but only for a service called `qubes.FileCopy`:

```
qubes.FileCopy+  e2e-doc-w1 -> e2e-doc-other   DENY   (denied by policy /etc/qubes-rpc/policy/qubes.FileCopy:3)
qubes.Filecopy+  e2e-doc-w1 -> e2e-doc-other   ASK    choices=...  [/etc/qubes/policy.d/90-default.policy:31]
```

On 4.3.2 the tools in a qube name `qubes.Filecopy` (8 occurrences across `qvm-copy`, `qvm-copy-to-vm`, `qvm-move` and the file manager helper), the service file in the target is `/etc/qubes-rpc/qubes.Filecopy`, and `/etc/qubes-rpc/policy/` is empty by default.

## Two ways to fix the page

- `patch/` rewrites the example in the R4.1+ format (`/etc/qubes/policy.d/`, five columns) and updates the column numbers in the text. `qubes-policy-lint` accepts the rules. The page's remark about commenting out the first row still holds: a copy without a target is then denied.
- Correcting only the name (`qubes.Filecopy`, two places in the page) also works on 4.3.2, because old-style files are still read through the `!compat-4.0` line in `35-compat.policy`. That line is announced for removal in R5.0, and the page's sentence "This rule was already in the policy file by default" is no longer true for that directory.

## Not tested

- A live `ask` prompt. The prompt decisions above come from the installed policy code, to keep dialogs off the shared host's screen.
- Debian templates.

## Files

- `logs/f04-filecopy.txt`: the run.
- `scripts/81-f04-baremetal.sh`, `scripts/pol.py`.
- `patch/`: the rewrite of the example (unsigned).
