# qubes-core-admin#1016: end-to-end test on bare-metal Qubes OS 4.3.2

What was tested: the `qubes.GetDate` dom0 service and `qvm-sync-clock` from three trees, installed in turn on a
real Qubes OS 4.3.2 dom0, called by real qubes over qrexec.

| Variant | Files | Source |
|---|---|---|
| `main` | `/etc/qubes-rpc/qubes.GetDate`, `/usr/bin/qvm-sync-clock` as shipped in `qubes-core-dom0-4.3.53-1.fc41` | identical to upstream `main` `d6f47cb4` (sha256 `f5d19dec…`, `2d5d7bd7…`) |
| `oldhead` | earlier PR head `09163b4f` | sha256 `121782a0…`, `c8ed25a2…` |
| `new` | PR head `d70e16bf` (commits `b70dffeb` + `d70e16bf`) | sha256 `b024ecca…`, `d6651b18…` |

The files were installed with `install -m 0755` to the same paths the package uses (the Makefile copies them
there unchanged; the PR's CI built and installed the RPM). The originals were restored afterwards and
`rpm -V qubes-core-dom0` reports no change to either file (`restore.log`).

## Host

Bare-metal Qubes OS 4.3.2 (`Qubes release 4.3.2 (R4.3)`), Xen `xen-4.19.6-7.fc41`, dom0 kernel
`6.18.64-1.qubes.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `python3-qubesadmin-4.3.36-1.fc41`,
`qubes-core-qrexec-dom0-4.3.15-1.fc41`, `xen_gntalloc` limit 1024 (`setup.log`). KSM was off in that dom0
(`/sys/kernel/mm/ksm/run` = 0).

Throwaway qubes (all removed afterwards): `e2e-p-clock` (the clock qube) and `e2e-p-c1` … `e2e-p-c6` (callers),
AppVMs on `fedora-44-xfce`, no network. `clockvm` was set to `e2e-p-clock` for the test and restored to its
default (none) afterwards.

The clock qube's `qubes.GetDate` was wrapped by `/usr/local/etc/qubes-rpc/qubes.GetDate` with three modes:
`normal` runs the stock service, `slow` sleeps 0.6 s first, `hang` never answers (`exec sleep 100000`).
Callers run `qrexec-client-vm @default qubes.GetDate+nanoseconds` (the same call the qubes' own time sync makes),
all at the same time from all six qubes. A caller counts as served when it prints a valid nanosecond timestamp.

## Results

| Scenario | main | oldhead | new |
|---|---|---|---|
| (a) 60 callers, clock qube answers normally: served | 60/60 | 60/60 | 60/60 |
| (a) 60 callers, clock qube takes 0.6 s: served | 31/60 | 14/60 | 60/60 (41 s) |
| (b) 30 callers, clock qube never answers: dom0 `qrexec-client`s to the clock qube | 24, still there after 75 s | at most 1 | at most 1 |
| (c) `clockvm` = dom0: qube calls `qubes.GetDate` | fails (`AssertionError` in qubesadmin) | fails | `2026-12-12T08:53:03,996303067+00:00` |
| (c) `clockvm` = dom0: `qvm-sync-clock` | rc=1, "Invalid date length … got 0" | rc=1, `AssertionError` | rc=0 |
| (d) `qvm-sync-clock` with a healthy clock qube | rc=0 | rc=0 | rc=0 |
| (d) `qvm-sync-clock` with a clock qube that never answers | still waiting after 40 s | not run | rc=1 after 10 s, nothing left behind |

Notes:

- In (a) `slow`, `main` passes all 60 calls to the clock qube at once and about half of the callers get an
  empty answer with exit code 0. `new` passes them one at a time, so all are served; the last caller waited 41 s.
- In (b) the callers get no time with any variant (the clock qube never answers). The difference is what is left
  in dom0: with `main` every call keeps a `qrexec-client` (and its vchan) until the clock qube answers.
- (c) also shows the problem fixed by the first commit: run directly as the dom0 service user, the stock script
  ends in `assert vm_list_data.count(b"\n") == 1` / `AssertionError` (`c2.log`).
- Normal single calls with `new` return `2026-12-12T08:54:11+00:00` and `…,616492750+00:00` (`d.log`).
- Timings in `d.log` for `qvm-sync-clock` are not comparable, because the program sets the clock it measures
  with; `d-timing.log` repeats it 3 times per variant (all about 1 s, rc=0).
- Not tested: actual exhaustion of dom0's `xen_gntalloc` pages, and a real suspend/resume.

## Files

- `run.sh`: the script, run as `run.sh setup|a|b|c|d|restore` in dom0 under `flock /root/e2e/LOCK`
- `unit-tests.log`: the new unit tests against main, commit 1 and commit 2 (test commits `e56dd893`/`79a87d0b` have the same trees as the pushed `b70dffeb`/`d70e16bf`), plus CI's black and pylint
- `setup.log`, `a.log`, `b.log`, `c.log`, `c2.log`, `d.log`, `d-timing.log`, `restore.log`: raw output
- `main/`, `oldhead/`, `new/`: the exact files installed
