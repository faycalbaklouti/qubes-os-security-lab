# Facts for arkenoi/qubes-win-idd-driver#10 (rewrite of our own open issue)

Title: unchanged, "Testbed policy lets win-idd-mgmt open a shell in another qube and capture dom0 windows [sec:low]".

Repository form: the repository has no issue template; its other issues are short plain-text requests. Plain paragraphs, a numbered list for the two bugs, one fold for the trace.

## Security grounds (first lines)

- Attacker: a compromised `win-idd-mgmt` qube, the management qube of the optional developer testbed.
- Boundary: from that qube into any other qube (a shell, through `qubes.VMShell`) and into dom0 (images of dom0 windows).
- Precondition and how common: only users who installed the optional testbed scripts in dom0 (`dom0/12-install-policy-tagged.sh` or `mgmt/10-win-idd-all.policy`, and `dom0/15-install-window-screenshot-service.sh`); the user `.noarch.rpm` doesn't install them. The dom0 window leak also needs a dom0 window whose title contains the name of a testbed qube that has no mapped windows.
- Shown: on bare-metal Qubes OS 4.3.2 with real qrexec calls from the management qube, using main `6fc67415`: the management qube tagged an unrelated qube, then opened a shell in it, and the screenshot service returned a PNG of a dom0 window.

## The two bugs

1. The policy line `admin.vm.tag.Set * $DEV @anyvm allow target=dom0` lets the management qube set any tag on any qube. Setting `win-idd-testbed` on a qube unlocks `qubes.VMShell` in it, by the same testbed policy (and `admin.vm.volume.CloneFrom` on its volumes; that part was not run). Cause pointer: https://github.com/arkenoi/qubes-win-idd-driver/blob/57e6088338b049487d8e463b53d8596d8496bea3/dom0/12-install-policy-tagged.sh#L65 (the same rule is in `mgmt/10-win-idd-all.policy`, line 196 on current main).
2. When the target qube has no mapped windows, the screenshot service's second pass looks only at windows that carry no `_QUBES_VMNAME` and matches them by title. dom0's own windows never carry `_QUBES_VMNAME`, so this pass returns dom0 windows whose title contains the qube's name. (Correction, 16 Dec: an earlier body said the pass "doesn't check `_QUBES_VMNAME`"; that was wrong, the pass does check it and keeps windows without it.) Cause pointer: https://github.com/arkenoi/qubes-win-idd-driver/blob/57e6088338b049487d8e463b53d8596d8496bea3/dom0/15-install-window-screenshot-service.sh#L175-L182

- Affected: main at `6fc67415` (tested) and current main `57e60883` (16 Dec 2026; both lines are unchanged).
- Workaround: delete the `@anyvm` `admin.vm.tag.Set` line from the installed policy, and don't keep dom0 windows open whose title names a testbed qube while the screenshot service is installed.
- Fix: our open PR #11. It lets the management qube set only the `win-idd-testbed` tag, and only on qubes it created, and it drops the title fallback. With it, both calls on the unrelated qube were refused and the screenshot service returned nothing for the dom0 window; tagging the management qube's own qube, a shell in it, and a screenshot of a running qube's own window still worked.
- Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/arkenoi__qubes-win-idd-driver__11/README.md
- Optional, one link only: the image the management qube received on main (the dom0 window): https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/arkenoi__qubes-win-idd-driver__11/png/base-C1-captured-dom0-window.png

## Steps (for a maintainer with the testbed installed)

1. Install the testbed policy (`dom0/12-install-policy-tagged.sh`).
2. From `win-idd-mgmt`: `qrexec-client-vm <unrelated qube> admin.vm.tag.Set+win-idd-testbed`, then `qrexec-client-vm <unrelated qube> qubes.VMShell` and run `id` in it.
- Expected: both calls are refused.
- Actual (observed): both are allowed; the shell runs in the unrelated qube.

## Decisive lines for one fold (verbatim from run.log on the proof page, except that the test qube names are replaced by their role in angle brackets)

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

## Ending

Last line: `Written with AI assistance: AI models found the bugs, ran the tests in a Qubes OS 4.3.2 dom0 and wrote this text; no person re-ran the steps by hand.`

## Leave out

The paragraph about `open-url.exe` and `vm-file-editor.exe` in `v4.3.49` (a separate topic, already tracked in QubesOS/qubes-issues#11363 and #11364), the earlier parser and Xvfb folds (outside dom0), the full-screen dom0 image, lab qube names.

## Base text (round 3 result, already council-clean)

Write the body by keeping this text as it is, word for word, except the clause in item 2 about `_QUBES_VMNAME`, which must state bug 2 as the fact above says: the fallback matches by title the windows that carry no `_QUBES_VMNAME`, and dom0's own windows never carry one. Change nothing else.

````markdown
A compromised testbed management qube can open a shell in any other qube by sending qrexec calls that the testbed policy allows. It can also get images of dom0 windows whose title contains a testbed qube's name, while that qube has no windows of its own. Only users who installed the optional testbed scripts in dom0 are affected. The package's `.noarch.rpm` doesn't install them. Tests on Qubes OS 4.3.2 (main `6fc67415`) showed both: the management qube tagged an unrelated qube, then opened a shell in it. The screenshot service also returned a [PNG of a dom0 window](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/arkenoi__qubes-win-idd-driver__11/png/base-C1-captured-dom0-window.png).

1. The rule `admin.vm.tag.Set * $DEV @anyvm allow target=dom0` lets the management qube set any tag on any qube. The same policy allows `qubes.VMShell` in any qube tagged `win-idd-testbed`. See [the policy rule](https://github.com/arkenoi/qubes-win-idd-driver/blob/57e6088338b049487d8e463b53d8596d8496bea3/dom0/12-install-policy-tagged.sh#L65). `mgmt/10-win-idd-all.policy` has the same rule.
2. When the target qube has no mapped windows, the screenshot service [falls back to matching by title alone](https://github.com/arkenoi/qubes-win-idd-driver/blob/57e6088338b049487d8e463b53d8596d8496bea3/dom0/15-install-window-screenshot-service.sh#L175-L182) and doesn't check `_QUBES_VMNAME`. 

Both code paths are unchanged at `57e60883`.

Install the testbed policy, then run from `win-idd-mgmt`:

```
qrexec-client-vm <unrelated qube> admin.vm.tag.Set+win-idd-testbed
echo id | qrexec-client-vm <unrelated qube> qubes.VMShell
```

Expected: both calls are refused.
Actual: both calls are allowed, and `id` runs in the unrelated qube.

Until fixed, delete the `@anyvm` `admin.vm.tag.Set` line from the installed policy. While the screenshot service is installed, close dom0 windows whose titles name a testbed qube.

PR #11 fixes both bugs. The management qube can then set only the `win-idd-testbed` tag, and only on qubes it created. The PR also removes the title fallback. Full logs: [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/arkenoi__qubes-win-idd-driver__11/README.md).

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
