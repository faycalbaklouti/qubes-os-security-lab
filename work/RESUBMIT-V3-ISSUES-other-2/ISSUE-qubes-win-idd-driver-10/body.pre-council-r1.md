A compromised testbed management qube, sending qrexec calls that the testbed policy allows, can open a shell in any other qube and get images of dom0 windows. This only affects users who installed the optional testbed scripts in dom0: `dom0/12-install-policy-tagged.sh` or `mgmt/10-win-idd-all.policy`, plus `dom0/15-install-window-screenshot-service.sh`. The user `.noarch.rpm` doesn't install them. I tested on Qubes OS 4.3.2 using main at `6fc67415`. The management qube tagged an unrelated qube, then opened a shell in it. The screenshot service also returned a [PNG of a dom0 window](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/538c83c044c5158cf0adcac72f94a49eb42a9aa5/proofs/arkenoi__qubes-win-idd-driver__11/png/base-C1-captured-dom0-window.png).

There are two bugs:

1. The rule `admin.vm.tag.Set * $DEV @anyvm allow target=dom0` lets the management qube set any tag on any qube. After a qube gets the `win-idd-testbed` tag, the same policy allows `qubes.VMShell` in it. It also allows `admin.vm.volume.CloneFrom` on that qube's volumes, but I didn't test that part. The rule is [here](https://github.com/arkenoi/qubes-win-idd-driver/blob/57e6088338b049487d8e463b53d8596d8496bea3/dom0/12-install-policy-tagged.sh#L65), and the same rule is also in `mgmt/10-win-idd-all.policy`.
2. When the target qube has no mapped windows, the screenshot service [falls back to matching by title alone](https://github.com/arkenoi/qubes-win-idd-driver/blob/57e6088338b049487d8e463b53d8596d8496bea3/dom0/15-install-window-screenshot-service.sh#L175-L182) and doesn't check `_QUBES_VMNAME`. So it returns any dom0 window whose title contains the qube's name.

Both lines are unchanged on current main (`57e60883`).

To reproduce, install the testbed policy, then run this from `win-idd-mgmt`:

```
qrexec-client-vm <unrelated qube> admin.vm.tag.Set+win-idd-testbed
echo id | qrexec-client-vm <unrelated qube> qubes.VMShell
```

Expected: both calls are refused.
Actual: both calls are allowed, and `id` runs in the unrelated qube.

Until this is fixed, you can delete the `@anyvm` `admin.vm.tag.Set` line from the installed policy. While the screenshot service is installed, don't keep dom0 windows open whose title names a testbed qube.

PR #11 fixes both bugs. The management qube can then set only the `win-idd-testbed` tag, and only on qubes it created. The PR also removes the title fallback. With it, both calls on the unrelated qube were refused, and the screenshot service returned nothing for the dom0 window. Tagging a qube the management qube created still worked, and so did a shell in it and a screenshot of a running qube's own window. Full logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/538c83c044c5158cf0adcac72f94a49eb42a9aa5/proofs/arkenoi__qubes-win-idd-driver__11/README.md).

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
