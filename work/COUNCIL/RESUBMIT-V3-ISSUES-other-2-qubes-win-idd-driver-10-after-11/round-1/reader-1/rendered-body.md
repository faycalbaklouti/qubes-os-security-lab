A compromised testbed management qube can open a shell in any other qube using qrexec calls the testbed policy allows. It can also capture dom0 windows whose titles contain a testbed qube's name when that qube has no windows. This affects only users who installed the optional testbed scripts in dom0. The package's `.noarch.rpm` doesn't install them. On bare-metal Qubes OS 4.3.2, the management qube tagged an unrelated qube and opened a shell in it. The screenshot service also returned a [PNG of a dom0 window](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/arkenoi__qubes-win-idd-driver__11-r2/before/C1-returned.png).

1. The rule `admin.vm.tag.Set * $DEV @anyvm allow target=dom0` lets the management qube set any tag on any qube. It also allows `qubes.VMShell` in any qube tagged `win-idd-testbed`. See [the policy rule](https://github.com/arkenoi/qubes-win-idd-driver/blob/f8810d960c2386947877e16180fdadf8e010443f/dom0/12-install-policy-tagged.sh#L65). `mgmt/10-win-idd-all.policy` has the same rule.
2. When the target qube has no mapped windows, the screenshot service [falls back to matching by title](https://github.com/arkenoi/qubes-win-idd-driver/blob/f8810d960c2386947877e16180fdadf8e010443f/dom0/15-install-window-screenshot-service.sh#L175-L182) windows without `_QUBES_VMNAME`. Dom0 windows never carry one.

Both bugs remain at `f8810d96`.

Install the testbed policy, then run from `win-idd-mgmt`:

```
qrexec-client-vm <unrelated qube> admin.vm.tag.Set+win-idd-testbed
echo id | qrexec-client-vm <unrelated qube> qubes.VMShell
```

Expected: both calls are refused.
Actual: both calls are allowed, and `id` runs in the unrelated qube.

Until fixed, delete the `@anyvm` `admin.vm.tag.Set` line from the installed policy. While the screenshot service is installed, close dom0 windows whose titles name a testbed qube.

PR #11 lets the management qube set and remove any tag only on qubes it created. It removes the title fallback. Full logs: [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/arkenoi__qubes-win-idd-driver__11-r2/README.md).

[collapsed: Decisive lines from run.log]

Written with AI assistance: AI models found the bugs, ran the tests in a Qubes OS 4.3.2 dom0 and wrote this text, without a manual re-run.
