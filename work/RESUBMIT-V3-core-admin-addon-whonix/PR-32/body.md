Applications in Whonix qubes can read dom0's timezone from QubesDB despite Whonix using UTC. This affects all Qubes-Whonix users with a non-UTC dom0. core-admin omits the entry when `anon-timezone` is set, but nothing sets it for Whonix.

The add-on now sets `anon-timezone` on Whonix-Gateway and Whonix-Workstation templates and StandaloneVMs. App qubes and disposables inherit it from their template. The add-on sets it on qube creation, load or template change, and when a new template sets `whonix-gw` or `whonix-ws`. Existing installs get it at the next qubesd start. Existing values take precedence, so `qvm-features <template> anon-timezone ''` opts out. Kicksecure qubes are skipped.

Switching to a non-Whonix template restores local time because the app qube inherits the setting rather than storing it. `qvm-features <app qube> anon-timezone` therefore prints nothing.

<details><summary><strong>Testing and verification</strong></summary>

`main` needs qubes-core-dom0 >= 4.4.1, so on a nested Qubes OS 4.3.2 dom0 set to America/New_York I compared the stock 4.3.7 RPM with the same RPM rebuilt with this patch, which applies unchanged. On stock 4.3.7, an app qube using a whonix-workstation-18 clone read `America/New_York`. With the patch, the template got `anon-timezone=1` after a qubesd restart and after `qubes.PostInstall`, and the read failed in the app qube, a disposable and a StandaloneVM. Switching the app qube to a Fedora template restored local time, the `''` opt-out survived a qubesd restart, a Kicksecure qube didn't get the feature, and Tor bootstrapped to 100% on Whonix-Gateway. I didn't test `qvm-template install` of a downloaded template or the `main` build on 4.4; full logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/714d2dbd0b3e6f7779bdd43cdb80812e223c4570/proofs/QubesOS__qubes-core-admin-addon-whonix__32-v3/README.md).

</details>

<details><summary>Before (stock 4.3.7)</summary>

```
[r32-ws:user]$ qubesdb-read /qubes-timezone; echo qdb-rc=$?; date
America/New_York
qdb-rc=0
```

</details>

<details><summary>After (4.3.7 + this PR), qubes.PostInstall in the template, qubesd not restarted</summary>

```
r32-wst: anon-timezone=[1] whonix-ws=[1] kicksecure=[]
[r32-ws:user]$ qubesdb-read /qubes-timezone; echo qdb-rc=$?; date
Failed to read /qubes-timezone
qdb-rc=2
```

</details>

<details><summary>Lint on the PR head</summary>

```
$ PYTHONPATH=test-packages python3 -m pylint qubeswhonix
Your code has been rated at 10.00/10
$ black -l80 --check qubeswhonix
1 file would be left unchanged.
```

</details>

Fixes QubesOS/qubes-issues#11308

Written with AI assistance: AI models wrote the patch and this description and ran the tests in a Qubes OS 4.3.2 test VM, nothing was tested by hand, and the proof page lists the model for each step.
