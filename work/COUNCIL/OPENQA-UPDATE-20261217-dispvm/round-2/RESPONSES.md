# Round 2 responses (patch), author anthropic/claude-opus-5-5

`git diff --shortstat gh/release4.3..HEAD` before this round: 2 files changed, 39 insertions(+), 6 deletions(-);
after: 2 files changed, 37 insertions(+), 8 deletions(-) (the test shrank, the fix moved one check). Final commits
b52143a5 (fix) and 056b4248 (test), tree 23f57aaf3d3363d80e07861b4572fba37be0612f.

## Blocking

1. Live verification still pending. **Accepted.** The second run on the bare-metal 4.3.2 machine installs a build of
   exactly this tree (`qubes-core-dom0-4.3.55-1.C2`, SOURCE_COMMIT 056b4248, tree 23f57aaf) and runs, against
   signed 4.3.55 on the same machine: the preload drop while the preload is listed, starting and activating (twice
   each); an external destroy during `qvm-run --dispvm`; kill and shutdown during a start (early and late) and kill
   of a halted qube; a late start failure; killing a client while it starts its net qube; a plain disposable, a
   named one, a failed start, preload use and refill and drop, a plain AppVM; then, with qubesd stopped, TC_04,
   TC_10, all of TC_21 (test_012 and test_016 included) and TC_20 on fedora-44-xfce. After each scenario it checks
   for untracked domains (`xl list` against `qvm-ls`) and leftover volumes. Nothing is queued unless these pass.
2. Maintainers' decision. **Accepted.** The item is queued held; the Matrix reply asks ben and marmarek to choose
   this patch or a revert of #1005.

## Non-blocking

- Membership check before the lock: **fixed in the owner** (moved inside the lock, no second check).
- Lock scope: **kept** across `kill()` and `_delete_domain()`, as `admin.vm.Remove` holds it through disk removal.
- `prod-copy` between `cleanup()` and `start()`: **kept, with reason.** The kill-then-delete pattern in both comes
  from ben's "Skip cleanup of named disposables". The two differ on named disposables and on re-raising the start
  error; a shared helper would widen a stable-branch fix. Recorded in the lane note.
- Test fixture: **fixed.** `add_new_vm()` with `auto_cleanup=True`, no disk or storage mocks, `mock_coro` kept.
- `kill()` before the lock: **fixed.** The test now asserts that the `kill` mock is not called while the lock is
  held, then checks removal after release.
- First commit message: **fixed** with the proposed sentences. I added one sentence saying that main avoids the
  race because `kill()` cancels the start first ("Cancel startup on request for domain to stop"), which release4.3
  lacks, so a maintainer sees why this commit is release4.3-only.
- Second commit message: **fixed** (body dropped).
- PR body not supplied: **out of scope for this item.** It is written from the final diff after the shape round and
  reviewed in its own council item, OPENQA-UPDATE-20261217-dispvm-text.
