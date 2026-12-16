A compromised testbed management qube can open a shell in any other qube by sending qrexec calls that the testbed policy allows. It can also get images of dom0 windows whose title contains a testbed qube's name, while that qube has no windows of its own. Only users who installed the optional testbed scripts in dom0 are affected. The package's `.noarch.rpm` doesn't install them. Tests on Qubes OS 4.3.2 (main `6fc67415`) showed both: the management qube tagged an unrelated qube, then opened a shell in it. The screenshot service also returned a [PNG of a dom0 window](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/arkenoi__qubes-win-idd-driver__11/png/base-C1-captured-dom0-window.png).

1. The rule `admin.vm.tag.Set * $DEV @anyvm allow target=dom0` lets the management qube set any tag on any qube. The same policy allows `qubes.VMShell` in any qube tagged `win-idd-testbed`. See [the policy rule](https://github.com/arkenoi/qubes-win-idd-driver/blob/57e6088338b049487d8e463b53d8596d8496bea3/dom0/12-install-policy-tagged.sh#L65). `mgmt/10-win-idd-all.policy` has the same rule.
2. When the target qube has no mapped windows, the screenshot service [falls back to matching by title](https://github.com/arkenoi/qubes-win-idd-driver/blob/57e6088338b049487d8e463b53d8596d8496bea3/dom0/15-install-window-screenshot-service.sh#L175-L182) the windows that carry no `_QUBES_VMNAME`, and dom0's own windows never carry one.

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
