# QubesOS/qubes-core-admin#1023: qubes.FeaturesRequest refuses more than 1024 entries (live test of the first commit)

Any qube can keep qubesd busy for tens of seconds with one features request that announces tens of thousands of features. Meanwhile, calls to qubesd from every qube stall. The request also makes `qubes.xml` megabytes larger. The tested commit refuses a request with more than 1024 entries before qubesd reads any value. With it, a request with 20,000 entries was refused in 0.34 s and stored nothing. Unmodified `main` took 24.31 s and stored all 20,000. The test ran on 12 Dec 2026 with built RPMs on Qubes OS 4.3.2 under KVM, with a supporting run on bare metal. The logs are [part-b-u7-01.log](part-b-u7-01.log) and [part-b-tail.log](part-b-tail.log).

The pull request is still open on 18 Dec 2026. Its description now links [the run of the revised change](../QubesOS__qubes-core-admin__1023/README.md), from 14 Dec, instead of this page. This page tested the original PR commit.

## The cause and the change

The default policy allows every qube to call `qubes.FeaturesRequest` with dom0 as the target, in `/etc/qubes/policy.d/90-default.policy:25`. Inside qubesd, `QubesMiscAPI.qubes_features_request()` in `qubes/api/misc.py` lists every requested key in the QubesDB of the caller. It then reads each value synchronously inside the event loop of qubesd. An extension, `SupportedFeaturesExtension.supported_rpc()` in `qubes/ext/supported_features.py`, then acts on the request. It stores every `supported-rpc.*=1` entry as a persistent feature on the calling qube, app qubes and disposables included.

So an unprivileged user in any running qube can write tens of thousands of `/features-request/supported-rpc.*` keys into its local QubesDB and call `qubes.FeaturesRequest`. That blocks qubesd for tens of seconds, which stalls the `admin.*` and `qubes.*` calls of every qube. It also makes `/var/lib/qubes/qubes.xml` megabytes larger.

The tested commit is `84dc557e1c4a3e7ceb7ba451f08e3c1ab5da38dd`, "api: limit the number of entries in qubes.FeaturesRequest". It is PGP-signed and based on `main` `d6f47cb426bfe65aff8cc444d37cde7e147d5c3d`. It defines `MAX_FEATURES_REQUEST = 1024` and refuses a request where `len(keys) > MAX_FEATURES_REQUEST`. The check runs right after `untrusted_qdb.list(prefix)`, before any value is read, with `self.enforce(..., reason="Too many requested features")`.

## Why 1024 leaves room

These are the feature counts of the installed templates on Qubes OS 4.3.2 ([part-a-u7-02.log](part-a-u7-02.log)):

| Template or guest | Features on the qube | Requested after install | `supported-rpc.*` |
|---|---:|---:|---:|
| `debian-13-xfce` | 88 | 70 | 42 |
| `fedora-44-xfce` | 92 | 74 | 45 |
| `whonix-gateway-18` | 96 | 79 | 45 |
| `whonix-workstation-18` | 98 | 83 | 47 |
| Windows QWT (`advertise-tools.exe`) | n/a | uses `qubes.NotifyTools` (5 fixed `/qubes-tools/*` keys) | 0 |

The limit of 1024 is more than 12 times the largest count, the 83 requested entries of `whonix-workstation-18`. `qubesdb-daemon` already bounds the length of keys and values. A key stays below 64 bytes through `QDB_MAX_PATH`, and a value below 3072 bytes through `QDB_MAX_DATA`. `supported_rpc()` replaces the earlier `supported-rpc.*` entries instead of adding to them across calls. So the limit also caps what `qubes.FeaturesRequest` can store for an app qube or a disposable, at 1024 boolean entries, about 70 KB in `qubes.xml`.

## Result with the built RPMs

Each run sent a request with 20,000 `supported-rpc.*=1` entries from an unprivileged app qube, as the user `user`. The build of main at `d6f47cb4` is `4.4.1-1.u7vbase`. The build with the change is `4.4.1-1.u7v84dc557e`. A probe in dom0 timed `admin.vm.List` calls meanwhile, and the refusal is a `ProtocolError`.

| | `main` | With the change |
|---|---|---|
| Result and duration of the request | `rc=0` in `24.31 s` | `rc=2`, refused, in `0.34 s` |
| Max latency of the dom0 probe | `24,251 ms` (median `180 ms`, 92 samples) | `434 ms` (median `229 ms`, 40/40 `rc=0`)* |
| `supported-rpc.*` stored | `20,000` | `0` |
| Size of `qubes.xml` | `68,958 -> 1,377,848` B | `68,958 -> 68,958` B (unchanged) |

On main, the `GetRandomizedTime` call of a second qube also timed out, at 120,090 ms with `rc=1`. The stock `4.3.53-1.fc41` answered the same request with `rc=0` in 13.42 s and stored all 20,000 entries. Its `qubes.xml` grew from `69,161 -> 1,318,051` B, and its latency probe window ended during the 41.8 s QubesDB write.

Boundary and normal-use checks with the change:

| Request | Result | Stored |
|---|---|---|
| `1025` entries | `rc=2` in `0.39 s` | `0` |
| `1024` entries | `rc=0` in `1.48 s` | `1024` |
| 85 entries through `qvm-features-request --commit`, 3 of them `supported-rpc.*` | `rc=0` | all 3 |

The 3 stored entries were `supported-rpc.qubes.Test{One,Two,Three}`. The concurrent latency stayed normal in these three checks.

\* A note on the run with the change, `AFTER-MAIN-FIX-84dc557e` in [part-b-u7-01.log](part-b-u7-01.log). During the earlier run on unmodified main, in the section `BEFORE-MAIN-BASE-d6f47cb4` of the log, the second probe hit `max_ms=120090 max_rc=1`. That probe was a `qvm-run` to `sys-net`. In the run with the change, the latency sampler of `admin.vm.List` in dom0 completed all 40 samples cleanly. It logged `dom0_admin_samples=40 median_ms=229 max_ms=434 max_at=17:38:03 max_rc=0`. `qubes.FeaturesRequest` returned `rc=2` in 0.34 s. The background wrapper of the `qvm-run` to `sys-net` had wedged after the earlier timeout. It was stopped from outside, so that the script could go on with the boundary and regression checks and restore the stock `4.3.53-1.fc41`.

## Supporting run on bare metal

This run was on bare-metal Qubes OS 4.3.2 with `qubes-core-dom0-4.3.53-1.fc41.noarch` and KSM off, to confirm the timings without nested virtualization ([bm-cross-20000.log](bm-cross-20000.log), [bm-swap-run.log](bm-swap-run.log)). It swapped in the 4.3 form of the change, because the handler differs on the 4.3 branch. The table shows `qubes.GetRandomizedTime` latency from an unrelated qube. The installed `qubes/api/misc.py` then had the sha256 `3de1dbb1...`.

| Request | qubesd stall | Latency of an unrelated qube |
|---|---|---|
| 20,000 entries, stock | 7.36 s | |
| 60,000 entries, stock | 24.60 s | 24,150 ms, against 22 ms normally |
| with the limit of 1024 | refused in 0.34 s | at most 61 ms |

During the refused request, the probe took 75 samples, with a median of 26 ms and a maximum of 61 ms (`bm-swap-run.log`).

## Unit tests and CI

[unit-ci.log](unit-ci.log) ran in a Fedora 43 CI container with Python 3.14.10, pytest 9.2.0, pylint 4.2.0, black and mypy.

- On unmodified main, with `qubes/api/misc.py` at `d6f47cb4`, the new test fails. `test_004_features_request_too_many` reports `AssertionError: ProtocolError not raised`.
- With `84dc557e`, all 23 tests in `qubes/tests/api_misc.py` pass in 1.45 seconds. Pylint rates the code 10.00/10, and `black --check -l 80` is clean.
- `mypy --ignore-missing-imports qubes/api/misc.py` is clean, with 0 issues.

## Environment of the run with RPMs

| | |
|---|---|
| System | Qubes OS 4.3.2 under KVM |
| dom0 kernel | `6.18.66-2.qubes.fc41.x86_64`, Xen 4.19.6 |
| KSM | off in dom0 (`/sys/kernel/mm/ksm/run = 0`), with `ksmd` active at the KVM host. The latencies above were measured in dom0, where it was off |
| Stock packages | `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-db-dom0-4.3.3-1.fc41.x86_64`, `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64`, `python3-qubesadmin-4.3.36-1.fc41.noarch` |

The built Fedora 41 RPMs were installed with `rpm -Uvh`, followed by `systemctl restart qubesd`:

- `qubes-core-dom0-4.4.1-1.u7vbase.fc41.noarch.rpm`, built from unmodified main at `d6f47cb426bfe65aff8cc444d37cde7e147d5c3d`.
- `qubes-core-dom0-4.4.1-1.u7v84dc557e.fc41.noarch.rpm`, the signed commit `84dc557e1c4a3e7ceb7ba451f08e3c1ab5da38dd`.

Afterwards the signed stock `qubes-core-dom0-4.3.53-1.fc41.noarch.rpm` was installed again. `rpm -V qubes-core-dom0` was clean, with only `.M....... /var/run/qubes`, which matches the state before the swap. The throwaway qubes were removed.

## Not covered

- Qubes OS 4.2.
- Running `/etc/qubes/post-install.d` inside a real template during a package upgrade with the 4.4.1 dom0 RPM installed. Instead, `qvm-features-request --commit` ran with 85 entries from an app qube. The feature counts of the four templates above were checked too: all have at most 83 requested entries, against the limit of 1024.

## Files

- [part-b-u7-01.log](part-b-u7-01.log) and [part-b-tail.log](part-b-tail.log): the runs with built RPMs before and after the change, the 1024 and 1025 boundary, the regression with 85 entries through `qvm-features-request`, and the restore of the stock RPM.
- [part-a-u7-02.log](part-a-u7-02.log): the live feature counts of the four templates.
- [bm-cross-20000.log](bm-cross-20000.log) and [bm-swap-run.log](bm-swap-run.log): the supporting runs on bare metal, before and after the limit.
- [unit-ci.log](unit-ci.log): pytest, failing before and passing 23 of 23 after, plus pylint, black and mypy.
- [0001-api-limit-the-number-of-entries-in-qubes.FeaturesReq.patch](0001-api-limit-the-number-of-entries-in-qubes.FeaturesReq.patch): the PGP-signed commit `84dc557e1c4a3e7ceb7ba451f08e3c1ab5da38dd`.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
