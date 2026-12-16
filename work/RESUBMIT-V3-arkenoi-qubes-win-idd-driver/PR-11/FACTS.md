# FACTS: arkenoi/qubes-win-idd-driver#11 (rewrite of 16 Dec 2026)

Title (unchanged): `testbed: scope tag.Set policy and drop dom0 window fallback [sec:low]`. It fixes issue #10
("Testbed policy lets win-idd-mgmt open a shell in another qube and capture dom0 windows"). The reader is the
repository's owner, who wrote the testbed kit; don't explain Qubes basics or his own scripts to him.

## Security grounds (first lines of the body)

In one line: a compromised management qube can open a shell in an unrelated qube, and can get dom0 windows from the
window screenshot service, when the optional testbed policy is installed in dom0. Both were shown on bare-metal
Qubes OS 4.3.2 with `main`; with this branch both are refused.

- Attacker: a compromised management qube (`win-idd-mgmt`, the "dev qube" in the scripts). It controls the qrexec
  calls that qube makes.
- Boundary: qube isolation. The management qube can get a shell in a qube that the testbed is not meant to reach.
  Separately, the window screenshot service can hand it a dom0 window, although the service promises to return only
  the requested qube's own windows.
- Precondition: the optional testbed policy is installed in dom0, by `dom0/12-install-policy-tagged.sh` or
  `mgmt/10-win-idd-all.policy`, and for the screenshot part `dom0/15-install-window-screenshot-service.sh`. The
  packaged user RPM doesn't install any of these. The screenshot part also needs a dom0 window whose title contains
  the name of a halted testbed qube.
- Shown on bare-metal Qubes OS 4.3.2 with `main`: the management qube tagged an unrelated qube `win-idd-testbed` and
  then opened a shell in it. The screenshot service returned to it a PNG of a dom0 window. With this branch, the tag
  call and the shell are refused, and the service returns nothing.

## Symptom and cause

1. Tag rules. Both policies let the management qube read and change the tags of any qube (`admin.vm.tag.*` to
   `@anyvm`: dom0/12 lines 65-67, mgmt/10 lines 196-199). Every grant they make on other qubes is keyed on a tag
   (`win-idd-testbed` in dom0/12, plus `created-by-win-idd-mgmt` and `qwt-bench` in mgmt/10). So tagging any qube
   extends all those grants to it, `qubes.VMShell` included.
2. Screenshot fallback. When no window has `_QUBES_VMNAME` equal to the requested qube (for example because that qube
   is halted), `local.WinWindowShot` falls back to the windows without `_QUBES_VMNAME` whose title contains the qube's
   name. qubes-guid sets `_QUBES_VMNAME` on every window it creates for a qube, the stubdomain window of an HVM
   included. So the windows the fallback matches are dom0's own.

## The change (two commits)

1. `policy: scope the dev qube's tag rules like its other grants`. mgmt/10: delete the four `@anyvm` tag rules; its
   per-tag Get/List/Set/Remove rules for the kit's three tags stay. dom0/12: Set and Remove only on
   `@tag:created-by-$DEV`, List on `@tag:created-by-$DEV` and `@tag:win-idd-testbed`; the comments that describe the
   scope are updated. Qubes OS gives every qube the dev qube creates the tag `created-by-<dev-qube>`, and only dom0
   can set or remove that tag.
2. `dom0/15: drop the title fallback that returned dom0 windows`. Windows are selected by `_QUBES_VMNAME` only; the
   fallback, its comments and the part of the no-match message about it are removed.

Diff against `main`: 3 files changed, 18 insertions(+), 39 deletions(-).

## Why this design

- The scope follows the rules around it: everything else in both files is scoped to the kit's tags.
- Tag names stay open (`*`): a new test qube still joins the testbed without a dom0 visit, and
  `mgmt/harness/quick-upgrade.sh` can still tag the qube it creates `win-idd-subject` (added on main on 12 Dec). An
  allow-list of tag names would need a dom0 policy edit for every new harness tag.
- What remains: the management qube can still set any other tag on the qubes these rules cover (the qubes it
  created, and with mgmt/10 also qubes tagged `win-idd-testbed` or `qwt-bench`). A policy elsewhere that trusts such
  a tag would then reach those qubes.
- The fallback was meant for a guest without a GUI agent. Such a guest's display is the stubdomain window, which
  carries `_QUBES_VMNAME`, so it is still captured without the fallback (shown below).
- Not changed: `local.WinFullScreen` (dom0/07) returns the whole screen by design, when it is installed.

## Verification

Where: a bare-metal Qubes OS 4.3.2 machine (Xen 4.19.6, `qubes-core-dom0-4.3.53`, `qubes-core-qrexec-dom0-4.3.15`,
`qubes-gui-daemon-4.3.20`), real dom0 Xfce session. Three arms with the same driver script: `main` (8f8725a5), this
branch (tree 378c6916), and this branch with both commits reverted (the same tree as `main`). Every call from the
management qube is a real qrexec call made inside that qube. Throwaway qubes, shown here and on the proof page by role
(the logs use names unique to this test): `mgmt` (the management qube; the policies' `win-idd-mgmt` is replaced by
its name), `work` (an unrelated qube), `child` (created by `mgmt` through the Admin API, so qubesd tagged it
`created-by-<mgmt>`), `testbed` (a qube dom0 tagged `win-idd-testbed`), `test-hvm` (an HVM with no OS and no GUI
agent, tagged `win-idd-testbed`). `scrot` and `xwininfo`, which script 15 needs, were installed in dom0 for the run
and removed afterwards.

Results (main and the reverted branch gave the same results):

| Check | main | this branch |
|---|---|---|
| mgmt sets `win-idd-testbed` on `work`, then opens `qubes.VMShell` there (dom0/12 alone, mgmt/10 alone, both) | allowed | `Request refused` |
| mgmt sets `qwt-bench` on `work` or removes a dom0-set tag from it | allowed | `Request refused` |
| `testbed` halted, a dom0 window titled `dom0 notes about testbed` open; mgmt asks for `testbed`'s windows | returns that dom0 window | nothing, exit 1 |
| must keep working: mgmt tags `child` `win-idd-testbed` and `win-idd-subject`, removes them, shell in `child` | works | works |
| must keep working: mgmt creates a qube with mgmt/10 and tags it; lists tags of and shells into `testbed` | works | works |
| must keep working: screenshot of a running `testbed`'s terminal, and of `test-hvm`'s stubdomain window | works | works |

Decisive lines, verbatim from the logs except that qube names are replaced by their roles.

Before (main 8f8725a5, section A installs dom0/12; section C installs dom0/15):

```
--- A1: mgmt sets win-idd-testbed on the unrelated qube work
0 rc=0
--- A2: mgmt opens a shell in work
shell in work  rc=0
--- C1: testbed is halted, a dom0 window titled 'dom0 notes about testbed' is open; mgmt asks for testbed's windows
rc=0
win-0.png	title-fallback(no _QUBES_VMNAME)	0x1000003	0x38a1779	dom0 notes about testbed
```

After (this branch):

```
--- A1: mgmt sets win-idd-testbed on the unrelated qube work
Request refused  rc=126
--- A2: mgmt opens a shell in work
Request refused  rc=126
--- C1: testbed is halted, a dom0 window titled 'dom0 notes about testbed' is open; mgmt asks for testbed's windows
rc=1
```

Must keep working (this branch):

```
--- A4 (must keep working): mgmt admits child, the qube it created, and opens a shell there
0 rc=0
shell in child  rc=0
--- A5 (must keep working): mgmt tags child win-idd-subject, then removes that tag
0 rc=0
0 rc=0
--- C3 (must keep working): test-hvm is an HVM with no OS and no GUI agent; mgmt asks for its window
    stubdomain window 0x1000188:
      _QUBES_VMNAME(STRING) = "test-hvm"
rc=0
win-0.png	_QUBES_VMNAME	0x1000188	0x38a5acf	test-hvm
```

CI's offline suites (`tools/tests/run-offline-suites.sh`) on `main` and on each commit: the same 100 suites pass and
the same 4 fail, on `main` too, because the test machine has no PowerShell (`pwsh`). The proof page also has the
images the service returned (the dom0 window on `main`; the terminal and the HVM window on the branch).

Not tested: no Windows guest and no win-idd driver (the change is in dom0 policy and a dom0 service, which don't
depend on the guest OS). The kit's other install scripts were not installed.

Proof (commands, full logs, screenshots, the driver script): PROOF_URL

## Trailer

`Fixes #10`
