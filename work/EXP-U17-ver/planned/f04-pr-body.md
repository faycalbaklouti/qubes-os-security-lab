Salt state dry runs (`test=True`) using `qvm.prefs` or `qvm.devices` currently mutate live qube properties and device assignments even while reporting `Result: None (unchanged=1)`, because `prefs()` and `devices()` in `_modules/ext_module_qvm.py` never check `__opts__['test']`.

Guard the live `setattr`/`delattr` and `assign`/`unassign` calls in `prefs()` and `devices()` with `if not __opts__.get('test'):`, matching `qvm.service`, `qvm.features`, `qvm.tags`, and `qvm.firewall` in the same file while still recording the predicted changes.

Fixes QubesOS/qubes-issues#9279

Note on CLI vs state test mode: as documented in `tests/tests-salt-call`, direct execution-module calls (`qubesctl qvm.prefs ... test=true`) do not set `__opts__['test']` in Salt for any `qvm.*` module (`qvm.create`, `qvm.tags`, etc.); `state.single ... test=True`, `state.sls ... test=True`, and `state.highstate test=True` set `__opts__['test'] = True`.

Observed on Qubes OS 4.3.2 (`qubes-mgmt-salt-dom0-qvm-4.3.8-1` vs rebuilt `4.3.8-3.u17` from `release4.3` `6f4eae2` + clean cherry-pick, nested lab, KSM on at L0):

```text
# Before (stock 4.3.8-1):
state.single qvm.prefs name=e2e-u17-9279 default_dispvm='' test=True -> Result: None, but default_dispvm changed to ""
state.single qvm.devices name=e2e-u17-9279 attach='[{"pci:dom0:00_1f.3": []}]' test=True -> Result: None, but pci assigned=['dom0:00_1f.3:*']
state.single qvm.prefs name=e2e-u17-9279 pcidevs='["00_1f.3"]' test=True -> Result: None, but pci assigned=['dom0:00_1f.3:0x8086:0x2930::p0c0500']

# After (patched 4.3.8-3.u17):
state.single / state.sls ... test=True -> Result: None with predicted Changes, default_dispvm stayed default-dvm, pci stayed []
state.sls u17_9279_test (test=False) -> Succeeded: 2 (changed=2), default_dispvm="" and pci=['dom0:00_1f.3:*']
```

Untested scope: `qvm.devices` `detach` has a pre-existing R4.3 `TypeError` on line 1178 (`DeviceAssignment(..., devclass=device_type)` instead of `DeviceAssignment.new(...)`), which fails before reaching `unassign()` and is left outside this PR.

Raw proof files: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a7b4e1c94258748a40f034c43f1767decb107adb/proofs/QubesOS__qubes-mgmt-salt-dom0-qvm__issue-9279-test-mode/README.md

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
