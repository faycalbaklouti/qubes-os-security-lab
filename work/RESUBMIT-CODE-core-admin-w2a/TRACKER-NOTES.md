# Tracker notes from the rework of five qubes-core-admin PRs (14 Dec 2026)

Written by Claude Fable 5.2. These notes are for our own tracker. Nothing here is queued for posting. Each note
says what breaks or what was found, how to see it, and where the patch and the test results are.

## 1. QubesOS/qubes-core-admin#1007 is withdrawn: a faster zero-block scan before a backup

What it was: before `qvm-backup` writes a volume, `get_sparse_map()` in `qubes/tarwriter.py` reads all of it and
compares every 512-byte block with a zero block, in Python. The PR checked a full all-zero 400 KiB buffer with
one comparison. The sparse map and the tar stream stay the same.

Why it is withdrawn: nobody reported the scan as a cause of slow backups, the benefit to a user was not shown,
and maintainers told us on 11 Dec what they think of gains of this size (PR-1007/DECISION.md).

The numbers, for whoever picks it up (bare-metal Qubes OS 4.3.2, seven scans per build): scan CPU time on a
fedora-44-xfce root volume 7.97 s before and 4.48 s after; on an empty 20 GiB volume 7.45 s before and 2.30 s
after. One backup per build of a qube with a 2 GiB private volume took 15.0 s and 15.4 s, which shows nothing
either way. Pages: the two links in PR-1007/FACTS.md.

If a user reports a slow scan: a smaller revision is sketched in PR-1007/PLAN.md, option B (one commit, the
first block of a full zero buffer goes through the existing loop, one test in `TC_00_TarWriter`). The patch of
the PR stays reachable as its commit 5ba01b24.

## 2. QubesOS/qubes-core-admin#1010 is withdrawn: protected tags copied through `tag-created-vm-with`

What happens on main (a9419362): when a qube creates another qube, `on_tag_add()` in `qubes/ext/admin.py` copies
the tags listed in the creator's `tag-created-vm-with` feature to the new qube. The Admin API refuses tags with
four prefixes (`created-by-`, `guivm-`, `audiovm-`, `relayvm-`) for every caller but dom0; that copy has no such
check.

How to see it: PR-1010/context/pr-1010-current-body.md has the trace of 12 Dec. A management qube whose feature
held one ordinary and four protected tags created a qube, and the new qube got all five.

Why the PR is withdrawn (PR-1010/DECISION.md): its filter checks the qube that creates, not the one that wrote
the feature. So for creators other than dom0 it also skips protected tags that dom0 sets. No additional access
was demonstrated, and no user reported a problem.

### Who can write the feature, and who can create qubes

Read on 14 Dec at the upstream branches; excerpts in PR-1010/context/sources-read-2026-12-14.txt.

- Writers other than dom0: the restore disposable of a paranoid-mode restore (on the qubes being restored;
  `85-admin-backup-restore.policy`, installed by default), and an interface qube made by the Salt formula (on
  itself and on the qubes it displays; the formula's two lines in `include/admin-local-rwx`). The permission
  handler refuses four other feature names; `tag-created-vm-with` and `set-created-guivm` pass.
- Creators other than dom0: the restore disposable; an interface qube whose pillar sets global `rwx` (the
  default for sys-gui, sys-gui-gpu and sys-gui-vnc); a restored qube that a crafted backup left with the tag
  `backup-restore-mgmt` (our QubesOS/qubes-issues#11358, with qubes-core-admin-client#543 and
  qubes-core-admin#1032 as proposed fixes).

Two configurations in which the writer and the creator can differ. Neither was tested.

1. A crafted backup, restored in paranoid mode, sets the feature of a restored qube and leaves it the management
   tag. The backup can already put the unprotected tag `backup-restore-in-progress` into that feature, and the
   restore policy then lets the restored qube configure the qubes it creates. This is #11358's question.
2. An interface qube without global permissions rewrites the feature of the restore disposable during a
   restore, if it displays that disposable. If it is the default for new qubes, it displays the restored qubes
   anyway. If it is not, a `guivm-<name>` tag in the feature gives it the formula's grants over restored qubes
   it doesn't display. The same writer can get the same result by writing `set-created-guivm` on the
   disposable, which qubesd doesn't refuse, so the tag adds nothing to what its write access already gives.

### Interaction with our own #1032

qubes-core-admin#1032 adds `backup-restore-` to the protected prefixes. The restore wrapper in dom0 sets the
restore disposable's feature to `backup-restore-in-progress` (qubesadmin/backup/dispvm.py line 175), and the
restore policy lets the disposable configure only qubes with that tag. With #1010's filter and #1032 both
merged, the qubes the disposable creates would not get the tag, and the restore could not configure them. Read
from the two diffs and the wrapper; not run. #1010 is withdrawn, so this cannot happen through us; whoever
revives the idea must put the check where the value is written.

### The design that would have the right owner (option D, not written)

Refuse a feature value that contains a protected tag when a caller other than dom0 sets
`tag-created-vm-with`, in `on_feature_set_or_remove()`, with one rule shared with `on_tag_set_or_remove()`.
It needs the value in the permission event (the handler gets it for Set), must keep Remove and the four refused
feature names as they are, and raises `qubes.exc.PermissionDenied`. It rejects the whole value, including
ordinary tags in it, and leaves stored values and other features alone. It would refuse the restore disposable
and the interface qube, so it changes which feature values a restore can import.

Tests it would need: in `qubes/tests/ext_admin.py` (`TC_50_Admin`) the handler with another caller refused, the
restore disposable refused, an ordinary value, a mixed value, and dom0 allowed; in `qubes/tests/api_admin.py`
through `call_mgmt_func` that a refusal changes nothing and saves nothing.

Other records: the PR's commit a25d39c9 keeps its tool co-author trailer, because nothing is pushed. Its
description has a paragraph about release4.3 that is out of date: release4.3 (d092db8b) has the same four
prefixes now, and the commit cherry-picks onto it.

## 3. QubesOS/qubes-core-admin#1011: what the smaller revision leaves open

What the revision does: qubesd refuses to start a qube while another qube on the same net qube, not halted, has
one of its IP addresses. The old head (1093 added lines) also refused property changes on running qubes and
tracked live interfaces. The revision is one handler of 24 lines.

Open cases, with what I saw on the 4.3.53 backport (PR-1011/logs/live/, steps R5 to R6b):

1. Two starts at the same moment. Two halted qubes with one manually set IP both start. So do two qubes that
   were never started, and two preloaded disposables of a disposable template with a manually set IP end up
   paused with the same IP. All of this happens with and without the commit. On 4.3 qubesd takes a qube's state
   from libvirt, and neither qube runs yet when the other is checked.
   On main (a9419362, read, not run) `start()` marks a qube as starting before `domain-pre-start` fires, so of
   two qubes that libvirt knows, the second is refused. A qube that libvirt doesn't know yet reports "Halted"
   until its domain is defined, so two first starts can still both pass.
   A second check at `domain-pre-spawn`, where the entries are written, would close this. It would refuse after
   storage has started. I did not write it: nothing reproduced the case on a build of main.
2. A change of `netvm`, `default_netvm` or `ip` on a qube that already runs. The old head refused these. I did
   not test any of them in this lane. A proper check needs a helper called when the property is set, and for
   `default_netvm` a check of all affected qubes before the first is detached. A live `ip` change stays open
   even then, because the running interface keeps the old address.
3. A disposable template with a manually set IP. A second disposable is refused while the first runs. On 4.3.53
   the refused disposable stayed behind as a halted qube until the test removed it, which is what 4.3 does with
   any disposable whose start fails. `qvm-run --dispvm` printed a Python traceback ending in
   `QubesVMNotStartedError: Domain is powered off` instead of the reason.
4. Preloading with such a template. After one preloaded disposable is used, the refill would start beside the
   other one and be refused. Not tested.

## 4. qmemman rewrites unchanged targets when no qube can take the free memory

Found while testing QubesOS/qubes-core-admin#1006, and left out of that PR to keep it to one problem.

What happens: `is_balance_req_significant()` adds the free Xen memory above the reserve to the memory a request
moves (`total_mem_transfer + abs(xenfree - XEN_FREE_MEM_LEFT)`). When no qube can take more memory and more than
150 MiB above the reserve stay free, every request counts as significant, although it moves nothing. qmemman
then writes the same target for every qube again on every memory report.

How to see it: on a host with memory to spare, run two qubes with `maxmem` 1000 MiB and let one of them change
its memory use every second. Count the `memory/target` writes and the ones that change the value. In my run on
4.3.53 (PR-1006/logs/live-session-2/run-stock.log, window B, 90 s) there were 380 writes, and 4 of them changed
a value.

A fix: count only what the request moves between qubes and Xen, for example the absolute sum of all changes
instead of the free memory. The first version of #1006 did that. With the interval of #1006 the rewrites drop
to one per 5 seconds (68 writes in the same window), which hides most of the cost and leaves the cause.

## 5. main only, not ours: an empty firewall rule list is refused by the Admin API

What breaks: on qubes-core-admin main (a9419362), `admin.vm.firewall.Set` with an empty payload is answered
with `ProtocolError: expected payload`. So removing the last firewall rule of a qube fails, for example
`qvm-firewall <qube> del --rule-no 0` on a qube with one rule. On 4.3.53 the same call is accepted.

How I saw it: once live, on 14 Dec, with a build of main's qubes-core-dom0 on Qubes OS 4.3.2 and
qubes-core-admin-client 4.3.36 (PR-1011/logs/live-main-attempt/run-main.log, the traceback at the top). Then at
the handler level with the repository's own test fixture (`call_mgmt_func(b"admin.vm.firewall.Set", b"test-vm1",
b"", b"")`): main raises `ProtocolError: expected payload`, v4.3.53 reaches the handler.

Where it comes from: `qubes/api/__init__.py` line 289 on main refuses an empty payload for every method
declared with `wants_payload=True`, and `admin.vm.firewall.Set` is declared so (`qubes/api/admin.py` line 2354).
`git log -S'"expected payload"'` on that file names 0843cf91 (authored 31 Dec 2024), which reached main with the
merge of PR #925 on 11 Dec 2026.

What I did not check: the client on its main branch (it may send something for an empty list), other methods
with the same declaration and a legitimately empty payload, and whether upstream already knows. It is code we
didn't write, on the development branch, found while testing something else. If it is confirmed with main's own
client, it is a regression with user impact and could be shared as one short factual note; that is the
orchestrator's decision, not this lane's.
