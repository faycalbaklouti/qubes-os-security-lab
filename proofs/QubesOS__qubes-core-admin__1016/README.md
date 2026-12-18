# QubesOS/qubes-core-admin#1016: dom0 stops waiting for a clock qube that never answers (bare-metal test)

The time service and clock sync tool in dom0 wait indefinitely for the clock qube. With the files from `main`, a clock qube that never answered kept 24 calls in dom0 for over 75 s, each with its own `qrexec-client`, and the clock sync never ended. With the PR head of 12 Dec 2026, dom0 kept at most one such call, the clock sync ended after 10 s with rc=1, and all 60 callers of a slow clock qube were served. The test ran on bare-metal Qubes OS 4.3.2, with real qubes calling `qubes.GetDate` over qrexec. The raw output is in [a.log](a.log) to [d.log](d.log).

The pull request is still open on 18 Dec 2026. Its description links [a newer record](../QubesOS__qubes-core-admin__1016-r2/README.md). That record has the live test of 14 and 15 Dec and the checks of the two commits of 16 Dec. This page tested the PR head of 12 Dec and an earlier head.

## Result

The columns show main as stock, oldhead as an earlier PR head and new as the PR head of 12 Dec. A caller counts as served when it prints a valid nanosecond timestamp.

| Scenario | main | oldhead | new |
|---|---|---|---|
| (a) 60 callers, clock qube answers normally: served | 60/60 | 60/60 | 60/60 |
| (a) 60 callers, clock qube takes 0.6 s: served | 31/60 | 14/60 | 60/60 (41 s) |
| (b) 30 callers, clock qube never answers: dom0 `qrexec-client`s to the clock qube | 24, still there after 75 s | at most 1 | at most 1 |
| (c) `clockvm` = dom0: qube calls `qubes.GetDate` | fails (`AssertionError` in qubesadmin) | fails | a timestamp, see below |
| (c) `clockvm` = dom0: `qvm-sync-clock` | rc=1, "Invalid date length … got 0" | rc=1, `AssertionError` | rc=0 |
| (d) `qvm-sync-clock` with a healthy clock qube | rc=0 | rc=0 | rc=0 |
| (d) `qvm-sync-clock` with a clock qube that never answers | still waiting after 40 s | not run | rc=1 after 10 s, nothing left behind |

- In (c), the qube that called `qubes.GetDate` with the new variant got `2026-12-12T08:53:03,996303067+00:00`.

- In (a) with the slow clock qube, main passes all 60 calls to the clock qube at once, and about half of the callers get an empty answer with exit code 0. The new variant passes them on one at a time, so all are served. The last caller waited 41 s.
- In (b) the clock qube never answers, so no caller gets the time. The variants differ in what stays in dom0. With main, every call keeps a `qrexec-client` and its vchan until the clock qube answers.
- (c) also shows the problem that the first commit fixes. Run directly as the dom0 service user, the stock script ends in `assert vm_list_data.count(b"\n") == 1` with an `AssertionError`, as [c2.log](c2.log) shows.
- Normal single calls with the new variant return `2026-12-12T08:54:11+00:00` and `…,616492750+00:00`, as [d.log](d.log) shows.
- The timings of `qvm-sync-clock` in [d.log](d.log) are not comparable, because the program sets the clock it measures with. [d-timing.log](d-timing.log) repeats it 3 times per variant: all took about 1 s, with rc=0.

## How the test worked

The dom0 service `/etc/qubes-rpc/qubes.GetDate` and `/usr/bin/qvm-sync-clock` came from three trees, installed in turn:

| Variant | Files | Source |
|---|---|---|
| `main` | as shipped in `qubes-core-dom0-4.3.53-1.fc41` | identical to upstream `main` `d6f47cb4` (sha256 `f5d19dec…`, `2d5d7bd7…`) |
| `oldhead` | earlier PR head `09163b4f` | sha256 `121782a0…`, `c8ed25a2…` |
| `new` | PR head `d70e16bf` (commits `b70dffeb` and `d70e16bf`) | sha256 `b024ecca…`, `d6651b18…` |

The files went to their package paths with `install -m 0755`. The Makefile copies them there unchanged, and the CI of the PR built and installed the RPM. After restoration, `rpm -V qubes-core-dom0` reports no change to either file ([restore.log](restore.log)).

The clock qube and six callers were throwaway app qubes on `fedora-44-xfce`, without network, removed afterwards. `clockvm` was set to the clock qube for the test and back to its default, none, afterwards. In the logs the names of the test qubes begin with `e2e-p-`: clock is the clock qube and c1 to c6 are the callers.

In the clock qube, `/usr/local/etc/qubes-rpc/qubes.GetDate` wrapped the service with three modes:

- `normal` runs the stock service.
- `slow` sleeps 0.6 s first.
- `hang` never answers (`exec sleep 100000`).

All six callers ran `qrexec-client-vm @default qubes.GetDate+nanoseconds` at the same time. Qube time sync makes the same call.

The machine:

- Bare-metal Qubes OS 4.3.2 (`Qubes release 4.3.2 (R4.3)`).
- Xen `xen-4.19.6-7.fc41`, dom0 kernel `6.18.64-1.qubes.fc41`.
- Packages:
  - `qubes-core-dom0-4.3.53-1.fc41`
  - `python3-qubesadmin-4.3.36-1.fc41`
  - `qubes-core-qrexec-dom0-4.3.15-1.fc41`
- The `xen_gntalloc` limit was 1024 ([setup.log](setup.log)).
- KSM was off in dom0 (`/sys/kernel/mm/ksm/run` = 0), so it didn't affect the timings above.

## Not covered

- An actual exhaustion of the `xen_gntalloc` pages of dom0.
- A real suspend and resume.

## Files

- [run.sh](run.sh): the script. It ran in dom0 as `run.sh setup|a|b|c|d|restore`, under `flock /root/e2e/LOCK`.
- [unit-tests.log](unit-tests.log): the new unit tests against `main`, commit 1 and commit 2, plus the black and pylint checks of CI. The test commit `e56dd893` has the same tree as the pushed `b70dffeb`. So does `79a87d0b` with `d70e16bf`.
- [setup.log](setup.log), [a.log](a.log), [b.log](b.log), [c.log](c.log), [c2.log](c2.log), [d.log](d.log), [d-timing.log](d-timing.log) and [restore.log](restore.log): the raw output.
- [main/](main/), [oldhead/](oldhead/) and [new/](new/): the exact files installed.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
