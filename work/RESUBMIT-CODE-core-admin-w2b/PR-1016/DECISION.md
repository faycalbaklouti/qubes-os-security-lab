# QubesOS/qubes-core-admin#1016: decision

Decision: **rewrite**, as one much smaller commit. Written by Claude Fable 5.2 on 14 Dec 2026 (first version
14:32 UTC, before any code; this version 2026-12-14T21:45Z, with the code written and rounds 1 to 3
answered).

## The PR today

Head `d70e16bf` on base `d6f47cb4`, two commits, +184 -5 in 5 files: `qubes-rpc/qubes.GetDate` +36 -2,
`qvm-tools/qvm-sync-clock` +13 -2, a new test module `qubes/tests/rpc_getdate.py` (134 lines) with its
`load_tests` and spec lines. No review, no comment by a person; one Codecov bot comment. Linked issue
QubesOS/qubes-issues#11373 (ours; `P: default`, `affects-4.3`, `needs diagnosis`, no maintainer comment).
Title tag `[bug:mid]`; the kind sweep of 14 Dec kept `bug` (denial of service only).

Symptom: dom0's `qubes.GetDate` passes a qube's request on to the clockvm and waits for it without a time
limit, and `qvm-sync-clock` reads the clockvm's answer without a time limit. A clockvm that accepts the call
and never answers leaves one `qrexec-client` in dom0 per request for as long as it likes, and a
`qvm-sync-clock` run never ends.

## Maintainer-view note

1. Owner: the two scripts each start one `qrexec-client` (through `clockvm.run_service()`) and are the only
   code that waits for it: `p.wait()` in `qubes.GetDate`, `p.stdout.read(36)` and the end of the `with` block
   in `qvm-sync-clock`. Places this patch changes: those two waits.
2. Existing helpers: `subprocess.Popen.wait(timeout=)` and `Popen.kill()`. qubesadmin's `run_service()` only
   offers `connect_timeout` (`qrexec-client -w`), which limits connecting to the agent, not a silent service;
   `run_service_for_stdio(timeout=)` reads without a size limit and doesn't kill the client.
3. Siblings: no other script in `qubes-rpc/` or `qvm-tools/` calls back into a qube and waits for it. Neither
   script has a unit test on `main`; `qubes/tests/rpc_import.py` is the one existing test of an RPC script.
4. Places this patch changes: the two waits, and the new test module with its `load_tests` and `%files` lines.

## Why the code doesn't stay as it is

- The lock is new machinery that the symptom doesn't need: a lock file, a polling loop and a second timeout
  (60 s) in a 50-line script. It also changes normal use: requests are passed on one at a time, and in our own
  run 60 callers with a clockvm that takes 0.6 s were served over 41 s. A time limit alone ends each waiting
  client. How many clients dom0 can afford at once is the subject of QubesOS/qubes-core-admin-linux#253 (the
  grant-page limit).
- The first commit ("detect dom0 as clockvm by name") is another problem. Its cause is in
  qubes-core-admin-client: `klass` on the object returned by `app.clockvm` sends `admin.vm.List` to dom0, gets
  every qube and hits `assert vm_list_data.count(b"\n") == 1`. Comparing the name in this script works around
  it at one call site. It becomes a tracker note.
- The timer thread in `qvm-sync-clock` would let a clockvm that sends a valid date and then stalls get its
  date accepted after 10 s, and it reports a silent stall as "Invalid date length".
- The test module is 134 lines, most of it for the lock and for the dom0 case.

## The revision

One commit on current `main` (54618967), e92e5710, tree a77cfdf7: both scripts wait for `qrexec-client` with
`p.wait(timeout=CLOCKVM_TIMEOUT)` (20 s), kill it on `TimeoutExpired`, print one line and exit 1.
`qvm-sync-clock` waits before it reads its 36 bytes. A new `qubes/tests/rpc_getdate.py` has one test per
script. The class is marked `skipUnlessGit`, because the scripts sit beside the package only in a checkout,
and it finds them from the test module's own location, as `rpc_import.py` does.

The limit is 20 s and not 10 s: `qrexec-client` gives up by itself after 10 s when the clockvm's agent doesn't
connect, and then cleans up. A limit of 10 s would kill it just before that.

| | PR today | revision |
|---|---|---|
| `git diff --shortstat` against the base | 5 files, +184 -5 | 5 files, +111 -1 |
| `qubes-rpc/qubes.GetDate` | +36 -2 | +10 -1 |
| `qvm-tools/qvm-sync-clock` | +13 -2 | +11 |
| `qubes/tests/rpc_getdate.py` (new, 19 of its lines are the license header) | +134 | +88 |
| `load_tests`, `%files` | +2 | +2 |

Duplication counts (code skill C3.7):
- `CLOCKVM_TIMEOUT = 20`, its comment and the `try: p.wait(timeout=...) except TimeoutExpired: p.kill()` block: 0 places
  on base, 2 on head, one per script. The two scripts are separate programs that import only qubesadmin and
  share no module, so there is no common place for either.

What the revision no longer does: it doesn't limit how many requests wait at the same moment. FACTS.md says
so, and the commit refers to #11373 without `Fixes`.

Changes beyond the reported hang, both in `qvm-sync-clock` and both from waiting before the read:
- A clockvm that sends a valid date and then keeps the call open no longer gets its date accepted. On `main`
  that run never ends, so no working setup depends on it.
- A clockvm that sends more than a pipe buffer of data after its date now runs into the time limit. On `main`
  the first 36 bytes were taken and the rest dropped. The clockvm's own `qubes.GetDate` prints one line.

## Must keep working (checked before and after)

1. A qube gets the time through dom0 from a clockvm that answers, with and without `+nanoseconds`.
2. 24 qubes' calls at once are all served (below the limit of about 31 that `main` has).
3. `qvm-sync-clock` in dom0 sets the clock from a clockvm that answers and exits 0.
4. clockvm unset: `qubes.GetDate` answers nothing with exit 0, `qvm-sync-clock` exits 0.
5. clockvm set but not running: `qubes.GetDate` answers dom0's time.

(clockvm = dom0 already fails on `main` and stays as it is; see the tracker note.)

## Found on the way (not part of this PR)

- clockvm = dom0: `qubes.GetDate` ends in an `AssertionError` from qubesadmin's `klass` (tracker note; the fix
  belongs in qubes-core-admin-client).
- `qubes.GetDate` ignores the exit code of `qrexec-client`, so a failed call to the clockvm looks like an
  empty answer with exit 0 (tracker note).

## Must-keep-working item 2 after the live runs (Claude Opus 5.5, writer-gate session, 15 Dec 2026)

This section replaces the correction that an availability-fallback turn appended at 03:32 and 03:58 UTC; I
checked every number again against the logs. Nothing above it changed.

Item 2 as first written ("24 qubes' calls at once are all served") holds on neither package, so it can't be
the criterion. It now reads: a burst of 24 calls is served as well with the commit as on stock, and no call of
a burst ends on the commit's new path (the 20 s limit).

- Bare metal, Qubes OS 4.3.2 with KSM off in dom0 (`logs/bm-01-bursts.log`, `logs/bm-05-journal.log`), three
  bursts per run: stock 20, 24 and 24 of 24 got the time, with the commit 20, 24 and 24, stock again 22, 22
  and 18. Every failure was exit 1 within 0.4 s, the slowest answer took 0.56 s, the policy daemon allowed all
  24 calls of every burst, and no script or client was left in dom0.
- Nested test system (`logs/live-01` to `live-03`, `live-11` to `live-15`): stock 13 to 22 of 24 in eight
  bursts, with the commit 17 to 22 in four. In 11 of these 12 bursts some calls end at the caller's 90 s
  limit (one or two where the log counts them, three in each probe; none in the first stock burst). At 25 s
  and 60 s no `qubes.GetDate` script and no `qrexec-client` is left in dom0 on either package
  (`live-14`, `live-15`), so those calls wait before they reach dom0's script, outside the code this commit
  changes.

The decision doesn't change.

## After council round 7 (Claude Opus 5.5, writer-gate session, 15 Dec 2026)

Round 7 (GPT 6.3 Astra, blocking) found that the test class asked git about the working directory
(`skipUnlessGit`) but loaded the scripts relative to the test module, so an installed copy run from inside an
unrelated git checkout failed with `FileNotFoundError` (reproduced in `logs/unit-arms.txt`). The class is now
skipped unless `qubes-rpc/qubes.GetDate` sits beside the test module, and the scripts are loaded from the same
place (`logs/unit-arms-r7.txt`). Nothing else in the code changed. Paragraph 2 of the commit message was
reworded on round 7's optional points.

After round 8 one comment line and one sentence of the message changed. Final commit 074da490, tree 8e99ab47:
5 files, +118 -1 against `main` (the test module is 95 lines instead of 88). The table above shows the earlier
+111 -1.
