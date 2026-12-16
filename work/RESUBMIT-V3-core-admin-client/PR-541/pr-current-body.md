On `connection-established`, `_invalidate_cache_all()` drops every cached power state (`qubesadmin/app.py:904`), and `VMCollection` uses the `state=` field of the `admin.vm.List` reply only for objects created after it (`get_blind()`, `qubesadmin/app.py:129-146`). qvm-start-daemon (`qubesadmin/tools/qvm_start_daemon.py:948`) and the domains widget (`refresh_all()` in qui-domains) then read every qube's power state, one `admin.vm.CurrentState` call each. Both list the qubes before their events connection opens, so this happens at every start and after every qubesd restart.

This fills the power state of existing objects from the same reply, but only where none is cached: an event-maintained value can be ahead of the reply (`domain-pre-shutdown` sets "Halting" while qubesd still reports "Running"). qubesd fills `state=` and the `admin.vm.CurrentState` reply from the same `get_power_state()`.

Evidence:
- Unit tests: `test_013_refresh_fills_power_state_cache` fails on main (unexpected `admin.vm.CurrentState`) and passes here; `test_014_refresh_keeps_cached_power_state` turns red if the fill overwrites a cached value; `test_015_refresh_without_state_keeps_cache_empty` checks that a reply without `state=` leaves the cache empty (the next read asks qubesd, as before). CI test job and pylint: no new failures.
- Call counts with the real handlers and qubesadmin's mock app (20 qubes), per `connection-established`: qvm-start-daemon 19 -> 0 `admin.vm.CurrentState` calls (39 -> 20 calls in total), qui-domains (desktop-linux-manager main) 20 -> 0 (41 -> 21), with the same GUI daemons started and the same menu rows shown. Qube Manager resets the cache itself before re-reading, so it is unchanged.

Tested on a bare-metal Qubes OS 4.3.2 machine (Xen 4.19.6, KSM off in dom0) with the whole `main` stack built as RPMs: qubes-core-dom0 `d6f47cb4` in both runs, this client's `main` `9bd168a` before and this PR after. With qui-domains and `qvm-start-daemon --all --watch` running on each library, qubesd was restarted, and qubesd's own `--log-dom0-call` log counted the dom0 Admin API calls in the next 30 s:

| 30 s after `systemctl restart qubesd` | main | this PR |
|---|---|---|
| `admin.vm.CurrentState` calls (all dom0 clients) | 127 | 0 |
| all dom0 calls | 883 | 153 |
| `qvm-ls` states; a qube started and stopped while both tools run | correct, both keep running | correct, both keep running |

The machine is shared: in the "main" window other tests also started and created qubes (11 `admin.vm.Start`, 3 `admin.vm.Create.*`), so the totals are not a clean comparison and part of the 127 may come from their tools. With this PR no dom0 client made a single `admin.vm.CurrentState` call, including both tools after their reconnect. Not measured: the per-tool counts on a live system (qubesd logs no client PID), and Qube Manager. The `admin.vm.device.webcam.Attached` errors in both traces come from the 4.3 widgets running against the 4.4 library.

<details><summary>main 9bd168a</summary>

```text
[11:57:21] ##### ARM before: pkgs/rpms/l1main541base
python3-qubesadmin-4.3.36-1.fc41      ########################################
[11:57:22] client now: python3-qubesadmin-4.4.3-1.l1main541base.fc41.noarch qubes-core-admin-client-4.4.3-1.l1main541base.fc41.noarch 
e813f5c19b241ebcf86b605df8c62e9289676b8b2d325228014f45d199003851 /usr/lib/python3.13/site-packages/qubesadmin/app.py
[11:57:32] user tools: 967466 /usr/bin/python3 /usr/bin/qui-domains;967526 /usr/bin/python3 -sP /usr/bin/qvm-start-daemon --all --watch;
[11:58:05] [before] dom0 Admin API calls in the 30 s after 'systemctl restart qubesd' (qubesd --log-dom0-call):
          401 received call b'admin.vm.property.Get'
          127 received call b'admin.vm.CurrentState'
           75 received call b'admin.vm.feature.Get'
           74 received call b'admin.vm.property.GetAll'
           59 received call b'admin.vm.feature.CheckWithTemplate'
           43 received call b'admin.vm.List'
           35 received call b'admin.vm.volume.Info'
           18 received call b'admin.vm.property.Set'
           16 received call b'admin.vm.feature.List'
           11 received call b'admin.vm.Start'
            6 received call b'admin.Events'
            4 received call b'admin.vm.feature.Set'
            4 received call b'admin.label.Get'
            3 received call b'admin.vm.volume.List'
            3 received call b'admin.label.List'
            2 received call b'admin.vm.Create.AppVM'
            1 received call b'admin.vm.Stats'
            1 received call b'admin.vm.Create.StandaloneVM'
[11:58:05] [before] admin.vm.CurrentState calls: 127; all calls: 883
[11:58:05] [before] regression: qvm-ls states, then start/stop e2e-l1-a while qui-domains runs
      dom0|Running
      e2e-l1-a|Halted
      e2e-l1-mgmt|Halted
[11:58:15] [before] e2e-l1-a: Running
[11:58:21] [before] e2e-l1-a: Halted
[11:58:21] [before] qui-domains / qvm-start-daemon still running: qui-domains yes start-daemon yes
      user journal: AttributeError: 'VirtualDevice' object has no attribute 'interfaces'
      user journal: Traceback (most recent call last):
      user journal: qubesadmin.exc.ProtocolError: no such method: 'admin.vm.device.webcam.Attached'
      user journal: Traceback (most recent call last):
      user journal: qubesadmin.exc.ProtocolError: no such method: 'admin.vm.device.webcam.Attached'
```

</details>

<details><summary>This PR</summary>

```text
[11:58:21] ##### ARM after: pkgs/rpms/l1pr541
python3-qubesadmin-4.4.3-1.l1main541ba########################################
[11:58:22] client now: python3-qubesadmin-4.4.3-1.l1pr541.fc41.noarch qubes-core-admin-client-4.4.3-1.l1pr541.fc41.noarch 
85eae584b2e3888cf32d91deb4300ee7a4d8d658f50420ea191e495ee415d3cb /usr/lib/python3.13/site-packages/qubesadmin/app.py
[11:58:32] user tools: 969700 /usr/bin/python3 /usr/bin/qui-domains;969712 /usr/bin/python3 -sP /usr/bin/qvm-start-daemon --all --watch;
[11:59:04] [after] dom0 Admin API calls in the 30 s after 'systemctl restart qubesd' (qubesd --log-dom0-call):
           69 received call b'admin.vm.property.GetAll'
           38 received call b'admin.vm.feature.CheckWithTemplate'
           18 received call b'admin.vm.feature.Get'
           12 received call b'admin.vm.List'
            9 received call b'admin.vm.property.Set'
            6 received call b'admin.Events'
            1 received call b'admin.vm.Stats'
[11:59:04] [after] admin.vm.CurrentState calls: 0; all calls: 153
[11:59:04] [after] regression: qvm-ls states, then start/stop e2e-l1-a while qui-domains runs
      dom0|Running
      e2e-l1-a|Halted
      e2e-l1-mgmt|Halted
[11:59:15] [after] e2e-l1-a: Running
[11:59:18] [after] e2e-l1-a: Halted
[11:59:18] [after] qui-domains / qvm-start-daemon still running: qui-domains yes start-daemon yes
      user journal: qubesadmin.exc.ProtocolError: no such method: 'admin.vm.device.webcam.Attached'
      user journal: Traceback (most recent call last):
      user journal: qubesadmin.exc.ProtocolError: no such method: 'admin.vm.device.webcam.Attached'
      user journal: Traceback (most recent call last):
      user journal: qubesadmin.exc.ProtocolError: no such method: 'admin.vm.device.webcam.Attached'
```

</details>

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/090448ad7a81e869169d20175e12bd5c52bf8366/proofs/QubesOS__qubes-core-admin-client__541/README.md

4.3 makes the same calls, but this does not apply there (`VMCollection` differs, and 4.3 lacks the power events of 6543311); a port would follow a backport of that.

Draft #445 rewrites `refresh_cache()`, so the two conflict there. #445 does not fill existing objects either; on top of it this is a 7-line change (tried, both test sets pass). I can rebase if #445 lands first, or offer those lines there, as you prefer.

Written with AI assistance.
