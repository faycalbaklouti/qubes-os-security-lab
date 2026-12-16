# Plan: QubesOS/qubes-core-admin-client#541, code and text

Written by Claude Opus 5.5 (the writer gate's choice while Fable is unavailable), 16 Dec 2026, lane RESUBMIT-V3-core-admin-client.

## Problem

When their events connection is (re)established, at every start and after every qubesd restart, qvm-start-daemon and the domains widget (qui-domains) read the power state of every qube. Each read is one `admin.vm.CurrentState` call, although the `admin.vm.List` reply they fetched just before carries `state=` for every qube. The client uses that field only for VM objects created from the reply (`get_blind()`), not for the existing objects whose cache `connection-established` has just emptied.

## Owner note (C1.2)

1. Owner: `VMCollection.refresh_cache()` in `qubesadmin/app.py`. It parses the reply into `_vm_dict` and reconciles the existing objects with it in one loop (it drops removed qubes, drops objects whose class changed, follows a rename). The state itself is `QubesVM._power_state_cache`, which `EventsDispatcher` keeps through `QubesBase._update_power_state_cache()`.
2. Reused: `get_blind()` already takes `self._vm_dict[item].get("state")` for new objects (Marek's 79c7392, "Cache power state when caching is enabled"). With the cache off, `refresh_cache()` already deletes `state` from the reply, so no second `cache_enabled` check is needed.
3. Siblings: `_invalidate_cache_all()` and `clear_cache()` empty the caches; `get_power_state()` asks qubesd only when the cache is empty.
4. Places this patch will change: one branch at the end of the existing reconcile loop.

C3.7 count, loops over `_vm_objects` in `refresh_cache()`: 1 on main, 2 on the posted head, 1 in this plan.

## Options

A. Keep the posted code: a second loop after the reconcile loop inside `if self.app.cache_enabled:`, a `typing.cast`, a five-line comment, and three tests. One test feeds a reply without `state=`, which qubesd's `admin.vm.List` always sends, so it only reaches a guard.
B. One more `elif` in the existing loop: an object whose name and class are unchanged and whose cache is empty takes the state from the reply. A cached state stays, because an event may have set a newer one (`domain-pre-shutdown` sets `Halting` while qubesd still lists the qube as running). Two tests: the fill, and an event's state surviving a later refresh.
C. Change something else: let `get_power_state()` read `_vm_dict` (it can be older than events applied since), or recreate the objects on reconnect (that breaks object identity, which `test_012` checks). Rejected.
D. Withdraw. Rejected: the repository's guide asks to keep the common path cheap ("it makes the common case execute yet another requests", #499), and the saving was measured live.

## Trade-offs and what the maintainers would prefer

- Marek on core-admin #999: "This now iterates 3 times over the rules". One pass over the objects, not two, so B.
- Marek's 79c7392 fills the power-state cache from the list reply with `.get("state")` and no extra guard; B does the same for existing objects.
- B doesn't fill a renamed object. That can't happen, because `name` is write-once in qubesd.
- Draft #445 (hippalectryon-0, open, updated 13 Dec) rewrites `refresh_cache()`, so either change conflicts with the other there. The text says so in one sentence.

## Commits (15 Dec standard), on `main` e0746d6

1. `Fill empty power state caches from admin.vm.List`: the fix. There is no `app:` prefix, because the history of `app.py` uses plain capitalized subjects ("Cache more power events"). The body explains why a cached state wins. No trailer, and no issue line, because no issue exists.
2. `tests: fill power state of existing qubes from admin.vm.List`: two tests in `TC_00_VMCollection` with the existing `expected_calls` fixtures. `test_013` fails on base; `test_014` passes on base and fails if the fill overwrites a cached state.

Each commit must pass pylint and the CI test job on its own.

## Proof

- Unit: three arms of the new tests (base, branch, fix reverted) in the `qubesos-ci` image; CI's pylint and test jobs on base and on each commit.
- Live: bare-metal Qubes OS 4.3.2 (KSM off in dom0, under `/root/e2e/LOCK`) with qubes-core-dom0 built from qubes-core-admin `main` d6f47cb4, which has the power events this cache relies on. Client RPMs in three arms: `main` e0746d6, this branch, `main` again. With qui-domains and `qvm-start-daemon --all --watch` running, qubesd's `QUBES_LOG_DOM0_CALL` log counts the dom0 calls in the 30 s after `systemctl restart qubesd`. Regression: `qvm-ls` states, a throwaway qube started and stopped, both tools still running. Stock packages are restored at the end.
- The kind and priority stay `perf:low`: fewer Admin API calls at reconnect, no functional change.

## Text

The reader needs first what the two tools do at reconnect and the calls that aren't needed, then the cause and the fix, then the one-sentence #445 conflict note. Below come the bold Testing and verification fold and the decisive lines (before, after, regression, unit). The title is the new subject plus `[perf:low]`.

## Choice

B.

## Revision after round 1 (council RESUBMIT-V3-core-admin-client-PR-541, GPT 6.3 Astra, 4 blocking points, all answered in round-1/RESPONSES.md)

- Commits, in this order: `tests: keep a power state set by an event across a refresh` (passes on the base), `Fill empty power state caches from admin.vm.List`, `tests: fill power state of existing qubes from admin.vm.List` (needs the fix). The fill test flips both states between the two list replies.
- Owner note, point 3, corrected: `clear_cache()` drops only the list (and, for `domain-add` and `domain-delete`, the named object); `_invalidate_cache_all()` also clears each object's power state. Renamed objects keep the old fallback: a later `admin.vm.CurrentState` call.
- Live regression, per arm: the daemon starts qubes-guid for a qube that was already running when it connected; after the qube's qubes-guid is stopped and qubesd is restarted, the reconnected daemon starts it again; qubes-guid follows a shutdown and a new start; full-screen captures of the domains widget's menu show the running qube after the reconnect and not after its shutdown; both tools' user journal errors are compared across arms. The qube population is recorded.
- #445: open draft, its `refresh_cache()` leaves existing objects alone, so the overlap is textual. The text mentions it only after the fill was ported onto #445's head and both test sets ran.
- Text: the tools ask separately for the power state of qubes they already listed. The fold names the development packages, the 4.4 power events this relies on, that 4.3 isn't changed here, and that the counts are dom0 totals.
