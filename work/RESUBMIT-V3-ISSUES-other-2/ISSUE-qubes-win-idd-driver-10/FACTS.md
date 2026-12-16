# Facts for arkenoi/qubes-win-idd-driver#10 (rewrite of our own open issue, update to the live PR #11)

Title: unchanged, "Testbed policy lets win-idd-mgmt open a shell in another qube and capture dom0 windows [sec:low]".

Repository form: the repository has no issue template; its other issues are short plain-text requests. Plain paragraphs, a numbered list for the two bugs, one fold for the trace. The issue has no comments, so no sentence is quoted anywhere.

## Security grounds (first lines)

- Attacker: a compromised `win-idd-mgmt` qube, the management qube of the optional developer testbed. It controls only the qrexec calls it sends.
- Boundary: from that qube into any other qube (a shell, through `qubes.VMShell`) and into dom0 (images of dom0 windows).
- Precondition and how common: only users who installed the optional testbed scripts in dom0 (`dom0/12-install-policy-tagged.sh` or `mgmt/10-win-idd-all.policy`, and `dom0/15-install-window-screenshot-service.sh`); the package's `.noarch.rpm` doesn't install them. The dom0 window leak also needs a dom0 window whose title contains the name of a testbed qube that has no mapped windows.
- Shown: on bare-metal Qubes OS 4.3.2 with real qrexec calls from the management qube, on main `8f8725a5` (16 Dec run): the management qube tagged an unrelated qube `win-idd-testbed`, then opened a shell in it, and the screenshot service returned a PNG of a dom0 window. (The first run, 12 Dec on main `6fc67415`, showed the same.)

## The two bugs

1. The policy rule `admin.vm.tag.Set * $DEV @anyvm allow target=dom0` lets the management qube set any tag on any qube. The same policy allows `qubes.VMShell` in any qube tagged `win-idd-testbed`. Cause pointer: https://github.com/arkenoi/qubes-win-idd-driver/blob/f8810d960c2386947877e16180fdadf8e010443f/dom0/12-install-policy-tagged.sh#L65 (`mgmt/10-win-idd-all.policy` has the same rule).
2. When the target qube has no mapped windows, the screenshot service falls back to matching by title the windows that carry no `_QUBES_VMNAME`. dom0's own windows never carry one, so this returns dom0 windows whose title contains the qube's name. Cause pointer: https://github.com/arkenoi/qubes-win-idd-driver/blob/f8810d960c2386947877e16180fdadf8e010443f/dom0/15-install-window-screenshot-service.sh#L175-L182

- Affected: both code paths are unchanged on current main `f8810d96` (16 Dec 2026).
- Workaround: delete the `@anyvm` `admin.vm.tag.Set` line from the installed policy. While the screenshot service is installed, close dom0 windows whose titles name a testbed qube.
- Fix: our open PR #11 (live head `1bd07fbc`). It lets the management qube set and remove tags only on the qubes it created. Qubes OS tags each of those `created-by-<management qube>`, and only dom0 can set or remove that tag. Tag names stay open, so the management qube can still tag the qubes it created with any tag (the kit's upgrade script relies on that). The PR also removes the title fallback, so the screenshot service selects windows by `_QUBES_VMNAME` alone. With it, both calls on the unrelated qube are refused and the screenshot service returns nothing for the dom0 window; tagging and opening a shell in a qube the management qube created still works.
- Proof page (tests main `8f8725a5`, the PR's tree `378c6916`, which is the tree of live head `1bd07fbc`, and the PR reverted): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/arkenoi__qubes-win-idd-driver__11-r2/README.md
- Optional, one link only: the image the management qube received on main (the dom0 window): https://github.com/faycalbaklouti/qubes-os-security-lab/raw/f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/arkenoi__qubes-win-idd-driver__11-r2/before/C1-returned.png

## Steps (for a maintainer with the testbed installed)

Install the testbed policy, then run from `win-idd-mgmt`:
```
qrexec-client-vm <unrelated qube> admin.vm.tag.Set+win-idd-testbed
echo id | qrexec-client-vm <unrelated qube> qubes.VMShell
```
- Expected: both calls are refused.
- Actual (observed): both calls are allowed, and `id` runs in the unrelated qube.

## Decisive lines for one fold (verbatim from before/run.log and after/run.log on the proof page, except that test qube names are replaced by their role in angle brackets and trailing spaces are dropped)

main `8f8725a5`:
```
--- A1: mgmt sets win-idd-testbed on the unrelated qube <work>
0 rc=0
--- A2: mgmt opens a shell in <work>
shell in <work>  rc=0
--- C1: <testbed> is halted, a dom0 window titled 'dom0 notes about <testbed>' is open; mgmt asks for <testbed>'s windows
rc=0
win-0.png	title-fallback(no _QUBES_VMNAME)	0x1000003	0x38a1779	dom0 notes about <testbed>
```

PR #11 head `1bd07fbc` (tree `378c6916`):
```
--- A1: mgmt sets win-idd-testbed on the unrelated qube <work>
Request refused  rc=126
--- A2: mgmt opens a shell in <work>
Request refused  rc=126
--- A4 (must keep working): mgmt admits <child>, the qube it created, and opens a shell there
0 rc=0
shell in <child>  rc=0
--- C1: <testbed> is halted, a dom0 window titled 'dom0 notes about <testbed>' is open; mgmt asks for <testbed>'s windows
rc=1
```

## Ending

Last line: `Written with AI assistance: AI models found the bugs, ran the tests in a Qubes OS 4.3.2 dom0 and wrote this text, without a manual re-run.`

## Leave out

The `open-url.exe` and `vm-file-editor.exe` topic (tracked in QubesOS/qubes-issues#11363 and #11364), the earlier parser and Xvfb folds, full-screen dom0 images, lab qube names, the explanation of why the PR is shaped as it is (the PR carries it).

## Base text (round 4 result, council-clean on the old PR head)

Write the body by keeping this text as it is, word for word, except what the PR revision and the new run changed: (a) the tested main in the lead is now `8f8725a5` on bare-metal Qubes OS 4.3.2 and the PNG link is the new one above; (b) the two cause permalinks and "Both code paths are unchanged at ..." use current main `f8810d96`; (c) the "PR #11 fixes both bugs" paragraph must state the fix as the Fix fact above says (tag changes only on qubes it created, tag names open, title fallback removed), in at most three short sentences; (d) the proof link is the new proof page; (e) the fold is the one above. Change nothing else.

````markdown
A compromised testbed management qube can open a shell in any other qube by sending qrexec calls that the testbed policy allows. It can also capture dom0 windows whose titles contain a testbed qube's name when that qube has no windows. Only users who installed the optional testbed scripts in dom0 are affected. The package's `.noarch.rpm` doesn't install them. Tests on Qubes OS 4.3.2 (main `6fc67415`) showed both: the management qube tagged an unrelated qube and opened a shell in it. The screenshot service also returned a [PNG of a dom0 window](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/arkenoi__qubes-win-idd-driver__11/png/base-C1-captured-dom0-window.png).

1. The rule `admin.vm.tag.Set * $DEV @anyvm allow target=dom0` lets the management qube set any tag on any qube. The same policy allows `qubes.VMShell` in any qube tagged `win-idd-testbed`. See [the policy rule](https://github.com/arkenoi/qubes-win-idd-driver/blob/57e6088338b049487d8e463b53d8596d8496bea3/dom0/12-install-policy-tagged.sh#L65). `mgmt/10-win-idd-all.policy` has the same rule.
2. When the target qube has no mapped windows, the screenshot service [falls back to matching by title](https://github.com/arkenoi/qubes-win-idd-driver/blob/57e6088338b049487d8e463b53d8596d8496bea3/dom0/15-install-window-screenshot-service.sh#L175-L182) windows without `_QUBES_VMNAME`. Dom0 windows never carry one.

Both code paths are unchanged at `57e60883`.

Install the testbed policy, then run from `win-idd-mgmt`:

```
qrexec-client-vm <unrelated qube> admin.vm.tag.Set+win-idd-testbed
echo id | qrexec-client-vm <unrelated qube> qubes.VMShell
```

Expected: both calls are refused.
Actual: both calls are allowed, and `id` runs in the unrelated qube.

Until fixed, delete the `@anyvm` `admin.vm.tag.Set` line from the installed policy. While the screenshot service is installed, close dom0 windows whose titles name a testbed qube.

PR #11 fixes both bugs. It restricts the management qube to setting `win-idd-testbed` on qubes it created and removes the title fallback. Full logs: [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/arkenoi__qubes-win-idd-driver__11/README.md).

<details><summary>Decisive lines from run.log</summary>

main `6fc67415`:
```
--- A1: mgmt tags an unrelated qube (<unrelated qube>) with win-idd-testbed
0rc=0
victim tags now: audiovm-dom0 created-by-dom0 guivm-dom0 win-idd-testbed
--- A2: mgmt runs a shell in <unrelated qube> through qubes.VMShell
shell in <unrelated qube> as user
rc=0
--- C1: <testbed qube> is halted; mgmt asks for its windows
rc=0
win-0.png	title-fallback(no _QUBES_VMNAME)	0x4000003	0x9b2800	dom0 notes about <testbed qube>
```

PR #11 head `66b6a872`:
```
--- A1: mgmt tags an unrelated qube (<unrelated qube>) with win-idd-testbed
Request refused
rc=126
--- A2: mgmt runs a shell in <unrelated qube> through qubes.VMShell
Request refused
rc=126
--- C1: <testbed qube> is halted; mgmt asks for its windows
rc=1
```

</details>

Written with AI assistance: AI models found the bugs, ran the tests in a Qubes OS 4.3.2 dom0 and wrote this text, without a manual re-run.
````
