# qvm.prefs and qvm.devices change qubes during a Salt dry run

Proof for [QubesOS/qubes-mgmt-salt-dom0-qvm#43](https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm/pull/43), related to [QubesOS/qubes-issues#9279](https://github.com/QubesOS/qubes-issues/issues/9279).

A state run with `test=True` should only report what it would change. With the stock package, the Salt states for qube preferences and devices change the qube anyway. They set the property or assign the PCI device, and still print `Result: None` as if nothing had happened. The fix skips these writes in test mode and still reports the predicted changes, as the states for services, features, tags and firewall rules already do.

## What was run

| | |
|---|---|
| System | Qubes OS 4.3.2 dom0, nested under KVM; python3-qubesadmin 4.3.36, salt 3007.15 |
| Stock | `qubes-mgmt-salt-dom0-qvm-4.3.8-1.fc41.noarch` from the Qubes `current` repository, signature checked (`logs/00-setup.txt`) |
| Patched | the stock SRPM rebuilt in a Fedora 41 container with [fix.patch](fix.patch) applied (`4.3.8-2.rv3testmode`, recipe in [build.sh](build.sh)) |
| Qube | a throwaway HVM AppVM with no net qube, deleted after the run |
| Script | [e2e.sh](e2e.sh), run once in dom0 |

`fix.patch` is the PR commit cherry-picked onto `release4.3`. It applies cleanly there. The two changed functions are identical on both branches.

Before each dry run the script resets the qube to `default_dispvm=default-dvm` with no PCI devices. After each run it reads the qube's state back with qubesadmin.

The three dry runs:

```
qubesctl --dom0-only state.single qvm.prefs name=<qube> default_dispvm='' test=True
qubesctl --dom0-only state.single qvm.devices name=<qube> attach='[{"pci:dom0:00_1f.3": []}]' test=True
qubesctl --dom0-only state.single qvm.prefs name=<qube> pcidevs='["00_1f.3"]' test=True
```

## Results

Every dry run printed `Result: None` with the predicted change in all three arms. The difference is what happened to the qube:

| Dry run | Stock 4.3.8-1 | Patched | Stock reinstalled |
|---|---|---|---|
| `qvm.prefs default_dispvm=''` | `default_dispvm` changed to none | unchanged | changed to none |
| `qvm.devices attach` PCI | `00_1f.3` assigned | nothing assigned | `00_1f.3` assigned |
| `qvm.prefs pcidevs` | `00_1f.3` assigned | nothing assigned | `00_1f.3` assigned |

Normal use still works. With the patched package, the same states without `test=True` applied every change, with `Result: True` each time. The default disposable went to none and then back to its default. The PCI device was assigned both through `attach` and through `pcidevs`.

Full output: [logs/1-stock.txt](logs/1-stock.txt), [logs/2-patched.txt](logs/2-patched.txt) (dry runs, then normal application), [logs/3-reverted.txt](logs/3-reverted.txt). The package swaps are in `logs/2-install.txt` and `logs/3-reinstall.txt`. They contain only Salt deprecation warnings printed by the package's `%post` script. `logs/9-cleanup.txt` shows the stock package back in place with `rpm -V` clean and the qube removed.

## Not covered

- Direct module calls such as `qubesctl qvm.prefs <qube> default_dispvm='' test=true`, the form used in the issue, still ignore `test=true`. The repository's `tests/tests-salt-call` already notes that direct module calls don't support test mode. Changing this would mean changing the argument handling that all `qvm.*` functions share.
- I couldn't exercise detaching a device with `qvm.devices`. It fails before it reaches the guarded call. It builds a device assignment with arguments that the constructor in python3-qubesadmin 4.3.36 doesn't accept (`DeviceAssignment(backend, port, devclass=...)`), so it raises `TypeError`. This separate bug isn't changed by this PR.
- A PCI device that is already assigned in a mode other than required isn't in the list `qvm.prefs pcidevs` compares against. A real run then skips it as already assigned, while a dry run reports it as a change. This comes from reading the code and wasn't run. The qube isn't changed either way.
- The test used one PCI device on one test system. KSM was on at the KVM host and off in the test dom0. This test doesn't depend on timing or memory.

Written with AI assistance: the patch, this page and the test script were written by AI, and the AI ran every test on the test system, with nothing checked by hand.

<!-- models: QubesOS/qubes-mgmt-salt-dom0-qvm#43 -->
## Models used for each step of QubesOS/qubes-mgmt-salt-dom0-qvm#43

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (lane EXP-U17; session counts, attribution.json) |
| verification | Claude Opus 5.5 (this lane: RPM build and stock/patched/stock-reinstalled end-to-end run on a Qubes OS 4.3.2 dom0, 16 Dec); earlier run by Gemini 4 Neon (lane EXP-U17-ver, self-report, superseded by this run) |
| code | Claude Opus 5.5 (this lane, transcript /srv/lanes/RESUBMIT-V3-mgmt-salt-dom0-qvm/out.jsonl on aws2, 364 assistant messages, all claude-opus-5-5); every changed line written again here. The earlier commit 35d4876 was by Gemini 4 Neon (lane EXP-U17-ver, self-report) |
| review | Claude Opus 5.5 (earlier judge JQ-EXP-U17-ver, self-report), GPT 6.3 Astra (council plan round 1), Claude Opus 5.5 (council patch round 2; Astra and Gemini 4 Neon failed, so this round is same-family and not counted as the cross-family review), Gemini 4 Neon (council shape round 3, ship), GPT 6.3 Astra (body prose round 1, cut and reader), Gemini 4 Neon (title prose round 1, cut and reader) |
| text | Claude Opus 5.5 (prose_writer.py, model=claude-opus-5-5; lane edits and cut-round finalisation by Claude Opus 5.5) |
| kind judgement | Claude Opus 5.5 (earlier judge JQ-EXP-U17-ver, [bug:mid], self-report; kept by this lane) |
<!-- /models: QubesOS/qubes-mgmt-salt-dom0-qvm#43 -->
