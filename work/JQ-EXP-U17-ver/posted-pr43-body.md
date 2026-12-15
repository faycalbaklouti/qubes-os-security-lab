A Salt dry run of `qvm.prefs` or `qvm.devices` changes the qube anyway. `qubesctl --dom0-only state.single qvm.prefs name=<qube> default_dispvm='' test=True` prints `Result: None` with the predicted change, but `default_dispvm` has already been changed. PCI assignments made through `qvm.devices` `attach` or `qvm.prefs` `pcidevs` are applied the same way.

`prefs()` and `devices()` never check test mode. This change skips their `setattr`/`delattr` and `assign`/`unassign` calls in test mode, as `service()`, `features()`, `tags()` and `firewall()` already do, and still reports the predicted changes.

Related to QubesOS/qubes-issues#9279. The command in that issue calls the module directly (`qubesctl qvm.prefs ... test=true`). Salt turns on test mode only for state runs, so a direct call hands `test=true` to the module as a plain keyword argument, and no `qvm.*` function reads it. `tests/tests-salt-call` already says direct module calls don't support test mode and uses `qubesctl state.single test=true ...` for dry runs, which is the form this PR fixes. Making direct calls honor `test=true` would mean changing the argument handling that all `qvm.*` functions share, so I left that out.

Tested on Qubes OS 4.3.2 running nested under KVM, comparing stock `qubes-mgmt-salt-dom0-qvm-4.3.8-1` with a 4.3.8-3 test build of `release4.3` plus this commit, which cherry-picks cleanly. `prefs()` and `devices()` are identical on `main` and `release4.3`.

| Run (`qubesctl --dom0-only ...`) | Stock 4.3.8-1 | With this change |
|---|---|---|
| `state.single qvm.prefs name=<qube> default_dispvm='' test=True` | `default_dispvm` changed to `""` | stays `default-dvm` |
| `state.single qvm.devices name=<qube> attach='[{"pci:dom0:00_1f.3": []}]' test=True` | PCI device assigned | nothing assigned |
| `state.single qvm.prefs name=<qube> pcidevs='["00_1f.3"]' test=True` | PCI device assigned | nothing assigned |
| `state.sls` applying both states, `test=True` then `test=False` | not run | dry run changes nothing, real run applies both |

The `detach` branch of `qvm.devices` gets the same guard, but I couldn't exercise it. It fails earlier: line 1178 calls `DeviceAssignment(backend, port, devclass=...)`, and `DeviceAssignment.__init__` has no `devclass` parameter, so it raises a `TypeError`. That is a separate problem and isn't changed here.

Proof and raw logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a7b4e1c94258748a40f034c43f1767decb107adb/proofs/QubesOS__qubes-mgmt-salt-dom0-qvm__issue-9279-test-mode/README.md

<details>
<summary>Before: stock qubes-mgmt-salt-dom0-qvm-4.3.8-1.fc41</summary>

```text
# host=dom0 boot_id=24496f04-737e-4e14-9bc8-e8e71ace04e5 date=2026-12-13T00:51:50Z
# package: qubes-mgmt-salt-dom0-qvm-4.3.8-1.fc41.noarch
# sha256 ext_module_qvm.py: 98ba302c44cb7a25184552ab137307655f632c5f58e2f1e44e2d089cb8349eb6  /srv/salt/_modules/ext_module_qvm.py
INITIAL default_dispvm=default-dvm
INITIAL pci assigned=[]
--- state.single qvm.prefs name=e2e-u17-9279 default_dispvm='' test=True ---
local:
----------
          ID: e2e-u17-9279
    Function: qvm.prefs
      Result: None
     Comment:  None
     Started: 00:51:52.770671
    Duration: 61.907 ms
     Changes:   
              ----------
              qvm.create:
                  ----------
                  default_dispvm:
                      ----------
                      new:
                          None
                      old:
                          default-dvm

Summary for local
------------
Succeeded: 1 (unchanged=1, changed=1)
Failed:    0
------------
Total states run:     1
Total run time:  61.907 ms
AFTER state.single qvm.prefs test=True -> default_dispvm=
--- state.single qvm.devices name=e2e-u17-9279 attach='[{"pci:dom0:00_1f.3": []}]' test=True ---
local:
----------
          ID: e2e-u17-9279
    Function: qvm.devices
      Result: None
     Comment:  None
     Started: 00:51:54.341390
    Duration: 68.317 ms
     Changes:   
              ----------
              qvm.devices:
                  ----------
                  pci:dom0:00_1f.3:
                      ----------
                      new:
                          [ATTACHED] ()
                      old:
                          None

Summary for local
------------
Succeeded: 1 (unchanged=1, changed=1)
Failed:    0
------------
Total states run:     1
Total run time:  68.317 ms
AFTER state.single qvm.devices attach test=True -> pci assigned=['dom0:00_1f.3:*']
--- state.single qvm.prefs name=e2e-u17-9279 pcidevs='["00_1f.3"]' test=True ---
local:
----------
          ID: e2e-u17-9279
    Function: qvm.prefs
      Result: None
     Comment:  None
     Started: 00:51:56.076864
    Duration: 116.301 ms
     Changes:   
              ----------
              qvm.create:
                  ----------
                  pcidevs:
                      ----------
                      new:
                          - 00_1f.3
                      old:

Summary for local
------------
Succeeded: 1 (unchanged=1, changed=1)
Failed:    0
------------
Total states run:     1
Total run time: 116.301 ms
AFTER state.single qvm.prefs pcidevs test=True -> pci assigned=['dom0:00_1f.3:0x8086:0x2930::p0c0500']
```

</details>

<details>
<summary>After + regression: patched qubes-mgmt-salt-dom0-qvm-4.3.8-3.u17.fc41</summary>

```text
# host=dom0 boot_id=24496f04-737e-4e14-9bc8-e8e71ace04e5 date=2026-12-13T01:18:18Z
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-mgmt-salt-dom0-qvm-4.3.8-3.u17.f########################################
Cleaning up / removing...
qubes-mgmt-salt-dom0-qvm-4.3.8-2.u17.f########################################
# installed: qubes-mgmt-salt-dom0-qvm-4.3.8-3.u17.fc41.noarch
# sha256 /srv/salt/_modules/ext_module_qvm.py: cd1fe6366358293b7e75385e23f5d60d1d91f24dd405d3fa2705539798795620  /srv/salt/_modules/ext_module_qvm.py
local:
    ----------
    beacons:
    clouds:
    engines:
    executors:
    grains:
    log_handlers:
    matchers:
    modules:
    output:
    pillar:
    proxymodules:
    renderers:
    returners:
    sdb:
    serializers:
    states:
    thorium:
    tops:
    utils:
    wrapper:
# sha256 cached ext_module_qvm.py: cd1fe6366358293b7e75385e23f5d60d1d91f24dd405d3fa2705539798795620  /var/cache/salt/minion/extmods/modules/ext_module_qvm.py
INITIAL default_dispvm=default-dvm
INITIAL pci assigned=[]
--- AFTER 1: state.single qvm.prefs name=e2e-u17-9279 default_dispvm='' test=True ---
local:
----------
          ID: e2e-u17-9279
    Function: qvm.prefs
      Result: None
     Comment:  None
     Started: 01:18:32.516331
    Duration: 12.507 ms
     Changes:   
              ----------
              qvm.create:
                  ----------
                  default_dispvm:
                      ----------
                      new:
                          None
                      old:
                          default-dvm

Summary for local
------------
Succeeded: 1 (unchanged=1, changed=1)
Failed:    0
------------
Total states run:     1
Total run time:  12.507 ms
AFTER state.single qvm.prefs test=True -> default_dispvm=default-dvm
--- AFTER 2: state.single qvm.devices name=e2e-u17-9279 attach='[{"pci:dom0:00_1f.3": []}]' test=True ---
local:
----------
          ID: e2e-u17-9279
    Function: qvm.devices
      Result: None
     Comment:  None
     Started: 01:18:34.378753
    Duration: 41.351 ms
     Changes:   
              ----------
              qvm.devices:
                  ----------
                  pci:dom0:00_1f.3:
                      ----------
                      new:
                          [ATTACHED] ()
                      old:
                          None

Summary for local
------------
Succeeded: 1 (unchanged=1, changed=1)
Failed:    0
------------
Total states run:     1
Total run time:  41.351 ms
AFTER state.single qvm.devices attach test=True -> pci assigned=[]
--- AFTER 3: state.single qvm.prefs name=e2e-u17-9279 pcidevs='["00_1f.3"]' test=True ---
local:
----------
          ID: e2e-u17-9279
    Function: qvm.prefs
      Result: None
     Comment:  None
     Started: 01:18:36.059476
    Duration: 64.645 ms
     Changes:   
              ----------
              qvm.create:
                  ----------
                  pcidevs:
                      ----------
                      new:
                          - 00_1f.3
                      old:

Summary for local
------------
Succeeded: 1 (unchanged=1, changed=1)
Failed:    0
------------
Total states run:     1
Total run time:  64.645 ms
AFTER state.single qvm.prefs pcidevs test=True -> pci assigned=[]
--- AFTER 4: state.sls u17_9279_test test=True ---
local:
----------
          ID: e2e-u17-9279-prefs
    Function: qvm.prefs
        Name: e2e-u17-9279
      Result: None
     Comment:  None
     Started: 01:18:37.725919
    Duration: 11.501 ms
     Changes:   
              ----------
              qvm.create:
                  ----------
                  default_dispvm:
                      ----------
                      new:
                          None
                      old:
                          default-dvm
----------
          ID: e2e-u17-9279-devices
    Function: qvm.devices
        Name: e2e-u17-9279
      Result: None
     Comment:  None
     Started: 01:18:37.737576
    Duration: 20.661 ms
     Changes:   
              ----------
              qvm.devices:
                  ----------
                  pci:dom0:00_1f.3:
                      ----------
                      new:
                          [ATTACHED] ()
                      old:
                          None

Summary for local
------------
Succeeded: 2 (unchanged=2, changed=2)
Failed:    0
------------
Total states run:     2
Total run time:  32.162 ms
AFTER state.sls test=True -> default_dispvm=default-dvm pci=[]
--- REGRESSION: state.sls u17_9279_test (live apply, test=False) ---
local:
----------
          ID: e2e-u17-9279-prefs
    Function: qvm.prefs
        Name: e2e-u17-9279
      Result: True
     Comment:  None
     Started: 01:18:39.507638
    Duration: 49.49 ms
     Changes:   
              ----------
              qvm.create:
                  ----------
                  default_dispvm:
                      ----------
                      new:
                          None
                      old:
                          default-dvm
----------
          ID: e2e-u17-9279-devices
    Function: qvm.devices
        Name: e2e-u17-9279
      Result: True
     Comment:  None
     Started: 01:18:39.557248
    Duration: 56.88 ms
     Changes:   
              ----------
              qvm.devices:
                  ----------
                  pci:dom0:00_1f.3:
                      ----------
                      new:
                          [ATTACHED] ()
                      old:
                          None

Summary for local
------------
Succeeded: 2 (changed=2)
Failed:    0
------------
Total states run:     2
Total run time: 106.370 ms
AFTER state.sls test=False -> default_dispvm= pci=['dom0:00_1f.3:*']
```

</details>

Written with AI assistance.