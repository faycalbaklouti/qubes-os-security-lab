# QubesOS/qubes-core-admin#1029: qubesd refuses a netvm change while an HVM uses its emulated network card

Untrusted software in a running HVM whose guest has no Xen PV network driver controls that qube's own traffic. Windows without the Qubes Windows Tools network driver is the common case. When the user moves such a qube to another net qube or cuts it off, its traffic still leaves through the old net qube, while `qvm-prefs` shows the new value. Users reported this in QubesOS/qubes-issues#6829, which the maintainers labelled `security`. I showed it on Qubes OS 4.3.2 with the Linux reproducer from the issue. The change in QubesOS/qubes-core-admin#1029 refuses such a change instead.

**Result: the change turns the silent failure into a refusal with a clear error, and the failure comes back when the change is taken out.** With the signed package, both kinds of change succeeded, and the HVM's packets kept arriving in the old net qube. With the change, both are refused until the qube is shut down. Qubes whose traffic does follow a change can still switch while running.

## What ships

| | |
|---|---|
| Base | qubes-core-admin `main` 54618967 |
| Commit 1 | `Refuse netvm change while the stubdomain has a vif` |
| Commit 2 | `tests: refuse netvm change while the stubdomain has a vif` |
| Tree of commit 2 | `655b64f80aa12ca887177435cf811490ce41c748` |

Commit 1 changes `qubes/vm/mix/net.py` and `qubes/app.py`. Commit 2 adds one test to each of their test modules. Signing the commits changes their hashes but not the tree. The live package was built from an earlier tree, `fdbe8d38`. Its two files outside the tests are the same git blobs as in the tree that ships, so the installed code is the code that ships. Both commits are in `commits.patch`.

## The live test of 14 Dec

The full record with scripts and logs is [proofs/QubesOS__qubes-core-admin__1029-r2](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/README.md).

| HVM on its emulated card, net qube A; net qube B is the other one | Signed 4.3.55-1 | With the change | Signed 4.3.55-1 again |
|---|---|---|---|
| `qvm-prefs <hvm> netvm <B>` while it runs | exit 0. Its packets keep arriving in A (19 in 20 s), none in B. | refused, exit 1, netvm unchanged | exit 0. 17 in A, none in B. |
| `qvm-prefs <hvm> netvm ''` while it runs | exit 0. 19 packets still arrive in A. | refused, exit 1 | exit 0. 19 still arrive in A. |
| The same change while it is halted, then start it | 19 in B, none in A | 19 in B, none in A | 20 in B, none in A |
| `qubes-prefs default_netvm <B>` while it and three other qubes use the default | exit 0. The three move, its packets stay in the old net qube (19). | refused, exit 1. The default is unchanged and all four keep their traffic. | exit 0, as in the first column |

The test ran on a nested Qubes OS 4.3.2 system with Xen 4.19.6-7 and the Linux stubdomain 4.3.4-1, not on real hardware. It is a functional test, so KSM, which was on in the host and off in dom0, doesn't matter: no result here depends on timing or memory. The HVM runs the Fedora 44 template with `xen_emul_unplug=ide-disks module_blacklist=xen_netfront`, which keeps only the emulated card. The patched package is the 4.3 branch, version 4.3.55, plus the change. It was built with `rpmbuild` from the spec file of the repository.

The decisive lines come from the two `dom0.log` files of that record:

```
# signed 4.3.55-1
### 19:40:23 qvm-prefs test-hvm netvm test-fwb
    exit code 0
    test-hvm     netvm=test-fwb   ip=10.137.0.25  running  vif: backend-domid=115 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=114 state=4  
  19:40:55 capture 2-after-netvm-fwb: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa   hvm=19
    in test-fwb   hvm=0
# with the change
### 19:49:52 qvm-prefs test-hvm netvm test-fwb
qvm-prefs: error: Cannot change netvm of test-hvm until it is shut down: its emulated network card would stay connected to the old netvm
    exit code 1
```

These kept working with the change. Running PV, PVH and PV-driver HVM qubes changed to another net qube, to none and back, and their packets followed. A refused `default_netvm` change left the other qubes connected. Setting the netvm the HVM already has, and resetting it to the default, both worked. The journal of qubesd had no unhandled exception in any step.

## Checks on each commit, 16 Dec

The commands of the repository's CI ran in a Fedora 41 container on the base and on each commit. They are the test suite, pylint, mypy and black. The results are in `ci.md`.

| Commit | Tests | pylint, mypy, black |
|---|---|---|
| base 54618967 | 1072 passed; 50 ids fail or error | clean |
| 1, the fix | 1072 passed; the same 50 ids | clean |
| 2, the tests | 1074 passed; the same 50 ids | clean |

The 50 ids are storage and pool tests. They need loop devices, LVM or ZFS, which the container lacks. Their list is in `failed-ids-base.txt`.

Both new tests fail on the base with only the tests added. They pass on commit 2 and fail again with the two files outside the tests reverted, as `arms.txt` shows. The branch merges into `main` fb2b66d8 without conflict. Both test modules pass on the merged tree, apart from the same four pool tests the container can't run.

## Not covered

- A Windows guest, and the MiniOS stubdomain.
- A paused HVM on its emulated card is now refused at once, where the change used to wait until it resumed. That follows from the code, because the check runs before the paused branch, and was not run.
- Real hardware.

## Files

- `commits.patch`: the two commits, as `git format-patch` writes them.
- `ci.md` and `failed-ids-base.txt`: the CI commands on the base and on each commit.
- `arms.txt`: the three arms of the new tests.

Models used: finding by users in QubesOS/qubes-issues#6829, the replaced first commit by Claude Opus 5.5, patch by Claude Fable 5.2 with about 14 test lines by Claude Opus 5.5, split into two commits and the tests commit message by Claude Opus 5.5, live test by Claude Opus 5.5 and Claude Fable 5.2, unit arms and CI by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5, cut-only text review and reader test by GPT 6.3 Astra.

Written with AI assistance: users reported the bug, and AI models wrote the patch and this page and ran the tests, with no check by hand.

<!-- models: QubesOS/qubes-core-admin#1029 -->
## Models used for each step of QubesOS/qubes-core-admin#1029

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | users (QubesOS/qubes-issues#6829) |
| first head replaced | Claude Opus 5.5 (lanes IF10, IF10-6829-REWORK, 13 Dec); nothing of it ships |
| patch | Claude Fable 5.2 (design, qubes/app.py, the check, fix commit message) with about 14 test lines and the docstring word "Linux" by Claude Opus 5.5, kept by Fable (lane RESUBMIT-CODE-core-admin, 14 Dec) |
| split and tests message | Claude Opus 5.5 (this lane, 16 Dec) |
| live test | Claude Opus 5.5 (scripts, first run, which failed on an earlier form of the check) and Claude Fable 5.2 (cause found, second run on the final code, r2 proof README), 14 Dec |
| unit arms ci | Claude Fable 5.2 (14 Dec); Claude Opus 5.5 (16 Dec, per commit) |
| review | 14 Dec council: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5; 16 Dec shape round: GPT 6.3 Astra |
| text | Claude Opus 5.5 (prose_writer.py in a clean context, claude-opus-5-5); cut-only round: GPT 6.3 Astra (cuts and the fresh-reader test, round 1 clean) |
| decision facts push item | Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-core-admin#1029 -->
