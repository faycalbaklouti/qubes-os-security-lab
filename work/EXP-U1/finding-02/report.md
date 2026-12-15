# Finding 02: parallel qubes.ReceiveUpdates calls get around the per-transfer size limit

The UpdateVM can call `qubes.ReceiveUpdates` several times at once. Each call gets its own size limit,
so together they can fill the dom0 root filesystem for as long as the UpdateVM keeps the connections
open. This is a denial of service only.

## Why it happens

- `/etc/qubes/policy.d/90-default-linux.policy:2` allows the call at any time:
  `qubes.ReceiveUpdates * @anyvm dom0 allow`. The script only checks that the caller is the UpdateVM.
- `qfile-dom0-unpacker.c` lines 83-96 limit one transfer to `min(4 GiB, 90% of free space)`. The free
  space is read when that transfer starts.
- `qubes-receive-updates` (4.3.26) takes no lock. Each call unpacks into its own
  `/var/tmp/qubes-updates-tmp*.UNTRUSTED` directory, which is removed only when the call ends.

## Who is affected

- Attacker: a compromised UpdateVM. No user action is needed; it does not have to wait for an update.
- Configuration: default.
- Effect: dom0 root filesystem full while the calls are held open. The space comes back when the
  connections close or the UpdateVM is shut down. No data is disclosed or changed. A single call can
  already take 4 GiB (or 90% of the free space when less than about 4.4 GiB is free), which is the
  intended limit; the bug is that the limit does not hold across calls.

## Proof

Evidence tier: Fedora 41 container with the real shipped `qfile-dom0-unpacker` and
`qubes-receive-updates` from qubes-core-dom0-linux 4.3.26. `qubesadmin` and the qrexec transport are
stubs, and a 320 MiB tmpfs stands in for the dom0 root filesystem. Not run on a live Qubes system.

Before (`poc/e2-diskfill.log`):

```
=== control: ONE call tries to send 290 MiB; the unpacker allows min(4 GiB, 90% of free space) ===
... qfile-dom0-unpacker ... returned non-zero exit status 122.
free before: 320 MiB, free after: 320 MiB

=== attack: FOUR calls at once, each 100 MiB (each under the per-call limit), connections held open ===
free before: 320 MiB, free while the 4 calls are held open: 20 MiB
```

After, with the patch (`poc/e2-patched.log`):

```
free before: 320 MiB, free while the calls are held open: 220 MiB
1 transfer directory(ies) in /var/tmp
call 2: Another update transfer is in progress
call 3: Another update transfer is in progress
call 4: Another update transfer is in progress
=== regression: one normal transfer of a signed package ===
exit: 0
```

The exit status lines of the four calls are missing from the after log because of a `set -e` slip in
the test script; the refusals and the free-space numbers are what the run shows.

## Fix

`patch/0001-qubes-receive-updates-allow-one-transfer-at-a-time.patch`: an exclusive, non-blocking
`flock` on `/run/qubes/qubes-receive-updates.lock` for the whole run. It is a separate lock from
`qubes-dom0-update.lock`, which `qubes-dom0-update` already holds while the UpdateVM calls back (the
tracker's earlier review noted that reusing that lock would deadlock). The patch was tested only in
the container above, not as a built package on a Qubes system.

## Duplicate check

- Tracker `verification/adversarial-review/04-cross-software-interactions.md` item 10 covers the
  missing lock, but for swapping packages during an update, not for the size limit. See
  `covered-clean.md`: the swap after the confirmation prompt does not work with dnf5.
- Advisories 41, 42 and 50 cover other `qfile-dom0-unpacker` bugs (uid fallback, limit parsing, a
  memory leak), not parallel calls.
- qubes-issues search for "ReceiveUpdates concurrent disk space": no result.
