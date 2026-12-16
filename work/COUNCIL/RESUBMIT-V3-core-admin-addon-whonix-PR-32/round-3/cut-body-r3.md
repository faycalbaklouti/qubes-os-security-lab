Applications in Whonix qubes can read dom0's timezone from QubesDB despite Whonix using UTC. This affects every Qubes-Whonix user whose dom0 isn't set to UTC. core-admin omits the entry when `anon-timezone` is set, but nothing sets it for Whonix.

The add-on now sets `anon-timezone` on Whonix-Gateway and Whonix-Workstation templates and StandaloneVMs. App qubes and disposables inherit it from their template. The feature is set when a qube is added or loaded, when its template changes, and when a new template sets `whonix-gw` or `whonix-ws`. Existing installs get it at the next qubesd start. Existing values take precedence, so `qvm-features <template> anon-timezone ''` opts out. Kicksecure qubes are skipped.

Inheritance lets an app qube return to local time when switched to a non-Whonix template. A per-qube setting would persist. `qvm-features <app qube> anon-timezone` prints nothing because the value is on the template.

<details><summary><strong>Testing and verification</strong></summary>

I tested on a nested Qubes OS 4.3.2 dom0 set to America/New_York. `main` needs qubes-core-dom0 >= 4.4.1, so I compared the shipped add-on 4.3.7 RPM with 4.3.7 plus this diff, which applies unchanged. With the stock RPM, an app qube on a clone of whonix-workstation-18 read `America/New_York`. With the patch, the template got `anon-timezone=1` both after a qubesd restart and after `qubes.PostInstall` ran in it. The read failed in the app qube, a disposable and a StandaloneVM. Switching the app qube to a Fedora template restored local time. The `''` opt-out survived a qubesd restart, Kicksecure got no feature, and Tor bootstrapped to 100% on Whonix-Gateway. I didn't test `qvm-template install` of a downloaded template or the `main` build on 4.4; full logs are on the [proof page](PROOF_URL).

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

Written with AI assistance: AI models wrote the patch and this description and ran the tests on a nested Qubes OS 4.3.2 lab, nothing was tested by hand, and the proof page lists the model for each step.
