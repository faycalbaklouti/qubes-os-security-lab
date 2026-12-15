# End-to-End Proof: `QubesOS/qubes-core-admin` (`qubes.FeaturesRequest` entry count limit)

Tested commit: `84dc557e1c4a3e7ceb7ba451f08e3c1ab5da38dd` (`api: limit the number of entries in qubes.FeaturesRequest`, PGP-signed, based on `main` `d6f47cb426bfe65aff8cc444d37cde7e147d5c3d`).

## What breaks and what changed

The default policy (`/etc/qubes/policy.d/90-default.policy:25`) allows `@anyvm` to call `qubes.FeaturesRequest` targeting `dom0`. Inside `qubesd`, `QubesMiscAPI.qubes_features_request()` (`qubes/api/misc.py`) lists every key under `/features-request/` in the caller's QubesDB and reads each value synchronously inside the `qubesd` event loop, and `SupportedFeaturesExtension.supported_rpc()` (`qubes/ext/supported_features.py`) stores every `supported-rpc.*=1` entry as a persistent feature on the calling qube (including AppVMs and disposables).

An unprivileged user in any running qube can write tens of thousands of `/features-request/supported-rpc.*` keys into its local QubesDB and call `qubes.FeaturesRequest`, blocking `qubesd` for tens of seconds (stalling `admin.*` and `qubes.*` calls system-wide) and bloating `/var/lib/qubes/qubes.xml` by megabytes.

Commit `84dc557e1c4a3e7ceb7ba451f08e3c1ab5da38dd` defines `MAX_FEATURES_REQUEST = 1024` and rejects requests where `len(keys) > MAX_FEATURES_REQUEST` via `self.enforce(..., reason="Too many requested features")` immediately after `untrusted_qdb.list(prefix)`, before reading any values.

## Why 1024 has wide headroom

Measured feature counts across installed templates on Qubes OS 4.3.2 (`part-a-u7-02.log`):

| Template / Guest | Total features on qube | Post-install requested features | `supported-rpc.*` |
|---|---:|---:|---:|
| `debian-13-xfce` | 88 | 70 | 42 |
| `fedora-44-xfce` | 92 | 74 | 45 |
| `whonix-gateway-18` | 96 | 79 | 45 |
| `whonix-workstation-18` | 98 | 83 | 47 |
| Windows QWT (`advertise-tools.exe`) | — | uses `qubes.NotifyTools` (5 fixed `/qubes-tools/*` keys) | 0 |

`MAX_FEATURES_REQUEST = 1024` gives more than 12x headroom above the largest template (`whonix-workstation-18` at 83 requested entries). Individual key lengths (`< 64` bytes via `QDB_MAX_PATH`) and value lengths (`< 3072` bytes via `QDB_MAX_DATA`) are already bounded by `qubesdb-daemon`, and `supported_rpc()` replaces prior `supported-rpc.*` entries rather than accumulating across calls, capping worst-case AppVM/DispVM feature storage from `qubes.FeaturesRequest` at 1024 boolean entries (~70 KB in `qubes.xml`).

## Environments tested

1. **Built-RPM end-to-end run on Qubes OS 4.3.2 nested-KVM lab (`part-b-u7-01.log`, `part-b-tail.log`):**
   - `dom0` kernel `6.18.66-2.qubes.fc41.x86_64`, Xen `4.19.6`, KSM off in `dom0` (`/sys/kernel/mm/ksm/run = 0`; outer KVM host had `ksmd` active).
   - Stock packages: `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-db-dom0-4.3.3-1.fc41.x86_64`, `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64`, `python3-qubesadmin-4.3.36-1.fc41.noarch`.
   - Built Fedora 41 RPMs tested via `rpm -Uvh` + `systemctl restart qubesd`:
     - `qubes-core-dom0-4.4.1-1.u7vbase.fc41.noarch.rpm` (unpatched `main` `d6f47cb426bfe65aff8cc444d37cde7e147d5c3d`)
     - `qubes-core-dom0-4.4.1-1.u7v84dc557e.fc41.noarch.rpm` (signed PR commit `84dc557e1c4a3e7ceb7ba451f08e3c1ab5da38dd`)
   - Signed stock `qubes-core-dom0-4.3.53-1.fc41.noarch.rpm` restored afterwards with `rpm -V qubes-core-dom0` clean (`.M....... /var/run/qubes`, matching pre-swap baseline) and throwaway qubes removed.
2. **Supporting bare-metal Qubes OS 4.3.2 run (`bm-cross-20000.log`, `bm-swap-run.log`):**
   - Bare-metal Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41.noarch`, KSM off), confirming timings without nested virtualization (20,000 entries: 7.36 s `qubesd` stall; 60,000 entries: 24.60 s `qubesd` stall and 24,150 ms vs 22 ms normal latency for an unrelated qube's `qubes.GetRandomizedTime` call; with the 1024-entry cap: rejected in 0.34 s and unrelated qube max latency 61 ms).
3. **Unit & CI checks (`unit-ci.log`):**
   - Fedora 43 CI container (`Python 3.14.10`, `pytest 9.2.0`, `pylint 4.2.0`, `black`, `mypy`):
     - Unpatched `main` (`qubes/api/misc.py` at `d6f47cb4`): `test_004_features_request_too_many` FAILS (`AssertionError: ProtocolError not raised`).
     - With `84dc557e`: 23/23 tests in `qubes/tests/api_misc.py` PASS in 1.45 s; `pylint` `10.00/10`; `black --check -l 80` clean; `mypy --ignore-missing-imports qubes/api/misc.py` clean (`0` issues).

## Summary of Built-RPM Results (`part-b-u7-01.log`, `part-b-tail.log`)

| Run / RPM | Request from unprivileged AppVM (`user`) | `FeaturesRequest` result & duration | Concurrent `dom0` `admin.vm.List` max latency | `supported-rpc.*` stored / `qubes.xml` size |
|---|---|---|---|---|
| Stock `4.3.53-1.fc41` | 20,000 `supported-rpc.*=1` entries | `rc=0` in `13.42 s` | *(probe window ended during 41.8 s QubesDB write)* | `20,000` stored; `69,161 -> 1,318,051` B |
| Built `main` base `4.4.1-1.u7vbase` (`d6f47cb4`) | 20,000 `supported-rpc.*=1` entries | `rc=0` in `24.31 s` | `24,251 ms` (median `180 ms`, 92 samples); second-qube `GetRandomizedTime` timed out at `120,090 ms` (`rc=1`) | `20,000` stored; `68,958 -> 1,377,848` B |
| Built fix `4.4.1-1.u7v84dc557e` (`84dc557e`) | 20,000 `supported-rpc.*=1` entries | `rc=2` (`ProtocolError`) in `0.34 s` | `434 ms` (median `229 ms`, 40/40 `rc=0`)* | `0` stored; `68,958 -> 68,958` B (unchanged) |
| Boundary & regression on `4.4.1-1.u7v84dc557e` | `1025` entries / `1024` entries / `qvm-features-request --commit` with 85 entries (3 `supported-rpc.*`) | `1025`: `rc=2` in `0.39 s`; `1024`: `rc=0` in `1.48 s`; `85` via CLI: `rc=0` | normal | `1025`: `0` stored; `1024`: `1024` stored; `85` CLI: all 3 `supported-rpc.qubes.Test{One,Two,Three}` stored |

*\*Factual note on `part-b-u7-01.log` (`AFTER-MAIN-FIX-84dc557e`):* During the preceding unpatched `BEFORE-MAIN-BASE-d6f47cb4` run, the secondary `sys-net` `qvm-run` probe hit `max_ms=120090 max_rc=1`. In `AFTER-MAIN-FIX-84dc557e`, the `dom0` `admin.vm.List` latency sampler completed all 40 samples cleanly (`median_ms=229`, `max_ms=434`, `max_rc=0`) and `qubes.FeaturesRequest` returned `rc=2` in `0.34 s`, while the background `qvm-run ... sys-net` wrapper process wedged after the earlier timeout and was terminated externally so the script could proceed through boundary/regression checks and restore stock `4.3.53-1.fc41`. On bare metal (`bm-swap-run.log`), the cross-qube `qubes.GetRandomizedTime` probe completed 75 samples during the refused flood with `median=26 ms`, `max=61 ms`.

## What was not tested

- Qubes OS 4.2.
- Running `/etc/qubes/post-install.d` inside a real `TemplateVM` during an RPM/DEB package upgrade with the `4.4.1` dom0 RPM installed (tested via `qvm-features-request --commit` with 85 entries from an AppVM and verified against actual feature counts of `fedora-44-xfce`, `debian-13-xfce`, `whonix-gateway-18`, and `whonix-workstation-18`, all <= 83 requested entries vs the 1024 cap).

## Files in this folder

- `part-b-u7-01.log`, `part-b-tail.log` — Built-RPM before/after, 1024/1025 boundary, 85-entry `qvm-features-request` CLI regression, and stock RPM restore trace on nested Qubes OS 4.3.2.
- `part-a-u7-02.log` — Live template feature counts (`fedora-44-xfce`, `debian-13-xfce`, `whonix-gateway-18`, `whonix-workstation-18`).
- `bm-cross-20000.log`, `bm-swap-run.log` — Supporting bare-metal Qubes OS 4.3.2 (KSM off) cross-qube latency traces before and after the 1024-entry cap.
- `unit-ci.log` — `pytest` (failing before, 23/23 passing after), `pylint 4.2.0` (`10.00/10`), `black --check -l 80`, and `mypy` output.
- `0001-api-limit-the-number-of-entries-in-qubes.FeaturesReq.patch` — PGP-signed patch (`84dc557e1c4a3e7ceb7ba451f08e3c1ab5da38dd`).
