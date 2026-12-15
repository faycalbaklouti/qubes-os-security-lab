# QubesOS/qubes-core-admin#1016: live test of the revision

PR: https://github.com/QubesOS/qubes-core-admin/pull/1016. Tested on 14 and 15 Dec 2026: the commit "Stop
waiting for a clockvm that never answers" (`074da490`, tree `8e99ab47c6b7a3ba9fb8089619dd075f93744a87`). It
replaces the two earlier commits of the PR.

Result: when the clock qube accepts a time request and never answers, the stock package waits for it forever.
A qube's call stays open until the qube gives up, its `qrexec-client` stays in dom0, and `qvm-sync-clock`
never finishes. Once enough calls are held, other qubes stop getting the time, even after the clock qube
answers again. With the commit, both scripts in dom0 give up after 20 seconds and leave nothing behind, and
qubes get the time again. The third run, on the stock package again, gives the results of the first.

## What was run

Two packages were installed in turn on a Qubes OS 4.3.2 dom0, and the same scripts ran after each one.

| Run | Package | Built from |
|---|---|---|
| 1 and 3 | `qubes-core-dom0-4.3.53-1.fc41` | the signed stock package |
| 2 | `qubes-core-dom0-4.3.53-1.pr1016.fc41` | v4.3.53 with an earlier version of the commit cherry-picked |

The two scripts in the tested package are byte-identical to the final commit's. The final commit differs from
the tested version only in its message and its test module. Neither version runs those
tests in dom0, because the scripts don't sit beside the installed tests. The PR targets `main`. The two
scripts are the same on `main`, `release4.3` and v4.3.53, and the commit cherry-picks onto both without a
conflict.

A clock qube is set as `clockvm`. Its `qubes.GetDate` is wrapped so that it answers normally, never answers,
sends a date 120 s ahead and then stalls, or sends that date followed by 200000 more bytes. A second qube
makes the calls. The test needs no network, so the service qubes were paused, and each case starts only when
both test qubes answer within 4 s.

## Results

| Case | Stock 4.3.53 | With the commit |
|---|---|---|
| The clock qube never answers; one call, then six at once, from a qube | each call waits until the caller gives up at 90 s; one `qrexec-client` per call stays in dom0 | each call ends after 20 s with exit 1; none stays |
| The same; `qvm-sync-clock` in dom0 | still running after 45 s | "ClockVM test-clock timed out, aborting!", exit 1 after 20 s |
| A date 120 s ahead, then a stall; `qvm-sync-clock` | still running after 45 s; the clock is unchanged | exit 1 after 20 s; the clock is unchanged |
| The same; a call from a qube | the date arrives, but the call ends only when the caller gives up at 90 s, and its client stays | the date arrives and the call ends after 20 s with exit 1; nothing stays |
| The same date, then 200000 bytes; `qvm-sync-clock` | exit 0 after about 1 s; dom0's clock is set 119 to 120 s ahead | exit 1 after 20 s; the clock is unchanged |
| 36 calls while the clock qube is silent for 30 s, then 24 more 55 s after the first | dom0 holds 29 `qrexec-client` processes for the clock qube at 10, 28 and 54 s and afterwards; none of the 24 later calls gets the time | dom0 holds 29 at 10 s and none at 28 and 54 s; 20 of the 24 later calls get the time |

The first two rows come from runs 1 to 3. The three rows with a date come from runs 21 to 23, and the last row
from runs 31 to 33. Both sets repeat the stock, commit, stock order (see "Cases that were run again").

In the last row, no call of the first batch got a date in any of the three runs. With the commit, 22 of them
ended after 20.6 to 22.2 s with exit 1, 3 at the caller's 90 s limit and 11 within 3.4 s. The 4 later calls
that got no time with the commit failed within 2 s, as in the bursts below. In the two stock logs the script
cuts the per-call lists at 500 and 300 characters. The counts above them cover every call, and
`raw/33-calls-complete.txt` has the complete list of the last run.

The fifth row is the one change in behaviour beyond the hang. `qvm-sync-clock` now waits for the call to end
before it reads, so it doesn't use the date of a call that runs into the limit. A clock qube that sends more
than a pipe buffer after its date makes such a call. The clock qube's own `qubes.GetDate` prints one line.

## Must keep working

These gave the same result on both packages:

- A normal answer, with and without `+nanoseconds`, in about 0.5 s.
- `qvm-sync-clock` corrects dom0's clock after it was set 90 s ahead.
- With `clockvm` unset, a call gets an empty answer with exit 0. With the clock qube halted, dom0 answers with
  its own time. With the clock qube paused, `qrexec-client` gives up by itself after its 10 s connection
  timeout, before the new limit.
- The qubesd journal has no "unhandled exception" line.

24 calls at once while the clock qube answers normally were also checked on bare metal, because on the nested
test system the share that gets an answer depends on its load:

| 24 calls at once | Stock 4.3.53 | With the commit |
|---|---|---|
| Bare metal, three bursts per run | 20, 24, 24 and 22, 22, 18 | 20, 24, 24 |
| Nested test system | 13 to 22 (8 bursts) | 17 to 22 (4 bursts) |

On bare metal every failed call ended within 0.4 s with exit 1, on both packages. The only new exit path of
the commit fires after 20 s. The policy daemon in dom0 allowed all 24 calls of every burst. On the nested
system some calls of 11 of the 12 bursts end only at the caller's 90 s limit, on both packages. At 25 s no
`qubes.GetDate` script and no `qrexec-client` is left in dom0 for them, so they wait before they reach the
script in dom0.

## Cases that were run again

In run 2, dom0's hourly `qvm-sync-clock` (cron, minute 0) called the clock qube during the case with the
200000 bytes. The test's clean-up for the next step kills every `qrexec-client` for the clock qube. It ended
the client of the cron run after 16 s, before the 20 s limit. The cron run then set dom0's clock about 104 s
ahead from the date already in its pipe. The test's next `qvm-sync-clock` set the clock back within 13 s. A
call that ends before the limit delivers its date, as on stock, where the read comes first. The three cases
with a date ran again in three runs away from minute 0 (`raw/21-*` to `raw/23-*`), and the table uses those
runs.

Also in run 2, the helper that should switch the clock qube back to normal answers didn't run, so its last
case says nothing about the commit. The last row of the table comes from a later set of three runs with a
time-based silent window (`raw/31-*` to `raw/33-*`).

The logs count "clockvm timed out" lines in dom0's journal, and the count stays 0 in every run. That message
goes back to the calling qube, not to dom0's journal, so the count shows nothing.

## Environment

- Qubes OS 4.3.2 in a nested KVM guest with 6 vCPUs, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41 and
  4080 MiB for dom0. KSM is on in the KVM host and off in dom0, and the time limits don't depend on it. The
  share of a burst that gets an answer depends on the load, which is why the burst check also ran on bare
  metal.
- Bare metal: Qubes OS 4.3.2 with 6 CPUs and 32 GB, KSM off in dom0, Xen 4.19.6 and the same package
  versions. There only `/etc/qubes-rpc/qubes.GetDate` was swapped, with the file from the tested package. The
  host was restored afterwards: `rpm -V qubes-core-dom0` reports what it reported before, and `clockvm` is back
  at its default.
- Stock packages: qubes-core-dom0 4.3.53-1.fc41, python3-qubesadmin 4.3.36, qubes-core-qrexec-dom0 4.3.15.
- The package was built with `rpmbuild` from the repository's own spec in a Fedora 41 container.
- After the test the signed stock package was put back, `clockvm` was set to its value from before the test,
  and the test qubes were removed (`raw/restore.txt`).

## Unit tests and CI

These ran on the final commit in a Fedora 41 container (`raw/unit-arms.txt`). Both new unit tests pass with
the commit. They fail with the two scripts from `main` ("SystemExit not raised") and pass again with the
commit. Two mutations make them fail: without the kill, and with the read before the wait. They run in a
plain clone, in a git worktree, and when started from inside another checkout. They are skipped ("outside
the source tree") when only the `qubes/` package directory is present, as in the installed package, both
when run from `/` and from inside a git checkout. In dom0, the installed package of the live run
skipped them too (`raw/installed-tests.txt`). That package had the earlier skip condition, so its log says
"outside git tree". The final condition was run in the container only.

black, pylint and mypy give the same result as on `main`: pylint rates the code 10.00/10 with no message.
pylint also reports the same 7 messages for the two scripts on `main` and on the commit. CI doesn't lint
them. The full unit suite, run with CI's command, has the same 50 failing tests in plain clones of `main` and
of the commit. They are storage and pool tests that need loop devices, LVM, btrfs or sudo, which the container
doesn't have. The commit adds the two new tests to the passing ones (1073 on `main`, 1075 with the commit,
`raw/ci.txt`).

## Not covered

- A real suspend and resume, after which every qube asks for the time at once. The bursts of 24 and 36 calls
  stand in for it.
- The commit doesn't change how many calls dom0 can keep open at once. QubesOS/qubes-core-admin-linux#253 is
  about that limit.
- With `clockvm` set to dom0, the call fails in qubesadmin, with and without the commit.

## Files

- `raw/00-setup.log`: the clock qube, its wrapper and the caller scripts.
- `raw/01-*` to `raw/03-*`: cases 1 to 11, one file per run.
- `raw/21-*` to `raw/23-*`: the three cases with a date, again.
- `raw/31-*` to `raw/33-*`: the recovery case, again. `raw/33-calls-complete.txt` lists every call of its last
  run.
- `raw/10-*` to `raw/15-*`: the repeated 24-call bursts and the two probes of where their slow calls wait.
- `raw/probe-*`: the two checks of run 2 (the helper and the hourly cron run).
- `raw/bm-*`: the bare-metal burst check, its journal lines and the restore of that host.
- `raw/package-swaps.txt`: every package change in dom0, with checksums, and the return to the stock package.
- `raw/unit-arms.txt` and `raw/ci.txt`: the unit tests and CI's commands.
- `raw/installed-tests.txt`: the new tests started from the installed package in dom0, where they are skipped.
- `raw/environment.txt`: the test system.
- `scripts/`: the scripts as they ran. The published copies use neutral names for the working directories,
  the test container and the two test qubes on the bare-metal host (`test-clock`, `test-call`). The name of
  the test in the swap log of that host is neutral too. Nothing else was changed.
- `traces.md`: the runs as folds for the PR text.

Models used: patch by Claude Fable 5.2 and Claude Opus 5.5, verification by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
