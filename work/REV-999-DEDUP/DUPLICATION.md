# Duplication in QubesOS/qubes-core-admin#999

Marek named this PR as an example of low code quality: "the amount of duplication in
https://github.com/QubesOS/qubes-core-admin/pull/999" (status room, 14 Dec 2026 11:42 UTC). This file lists every
repeated piece of logic in the PR's diff and what replaces it in the revision.

Line numbers in the middle column are in the files at the PR head `cbb0d31331fbda6254abc3334a99444c07b8b0e8`.
Line numbers in the right column are in the revision `b9dea620aa5313c03e1ee24a959e08c4feabbf35` (one commit on
main `54618967`).

## Why there was so much of it

Main already does nearly everything the fix needs. `Firewall.save()` skips expired rules, fires
`firewall-changed` (which rewrites the net qube's QubesDB) and starts a `call_later()` timer for the next expiry.
The bug is only that nothing starts that timer when rules enter memory another way: `load()` (after a qubesd
restart; `vm.firewall` is loaded lazily) and `clone()` (disposables).

The PR did not reuse `save()` for those two cases. It added a second path that drops rules, fires the event and
re-arms the timer on its own, then added handles, guards and tests to keep the two paths in step.

## Code

| # | Repeated in #999 | Where (cbb0d313) | In the revision (b9dea620) |
|---|---|---|---|
| 1 | Earliest expiry is computed twice: `_nearest_expire()` for `load()` and `clone()`, and the `nearest_expire` bookkeeping inside `_expire_rules()` for `save()` and the timer. | `qubes/firewall.py:517-522` (callers `:484`, `:508`); `:534`, `:540-544` (callers `:561`, `:614`) | One `min()` in `_schedule_expire_rules()`, `qubes/firewall.py:559-562`, called from `clone()` `:483`, `load()` `:503` and `save()` `:553`. |
| 2 | "Has this rule expired" is written twice. `_expire_rules()` compares `rule.expire.datetime <= now` itself instead of using the existing `Expire.expired`, and `Expire.expired` was changed from `<` to `<=` to match. `_schedule_expire()` tests it a third time (`expire_when <= 0.0`). | `qubes/firewall.py:537`, `:244`, `:601` | `save()` uses the existing `rule.expire.expired`, `:530`. `Expire` is untouched. |
| 3 | The timer callback `_on_expire_timer()` redoes `save()`'s work: it drops expired rules (and `save()` then runs the same pass again), fires `firewall-changed` itself in one branch, and re-arms the timer in a `finally` although `save()` re-arms it too. | `qubes/firewall.py:550-584` (pass `:561` and `:614`; event `:570` and `:639`; re-arm `:583-584` and `:641`) | The callback `_expire_rules()` only calls `save()`, `:512-519`. One place drops rules (`:530-536`), one fires the event (`:552`), one arms the timer (`:569`). |
| 4 | `load()` is split into `load()` and `_load_rules()` so the callback can re-read the file without scheduling. That needs a `has_file` branch with two code paths, because a disposable's cloned rules have no file. The path of `firewall.xml` is built a third time. | `qubes/firewall.py:486-508`, `:555-570` (path `:488`, `:555`, `:612`) | No split and no re-read. The callback works on the rules in memory. |
| 5 | One timer handle is cancelled from five places: `_schedule_expire()`, `_on_expire_timer()`, `Qubes.on_domain_deleted`, `NetVMMixin.on_domain_remove_from_disk_net` and `NetVMMixin.close()`. Removing a qube runs two of them. The callback also checks twice that the qube still exists. | `qubes/firewall.py:451`, `:604-608`, `:588`, `:552`, `:553`, `:583`; `qubes/app.py:1995-1996`; `qubes/vm/mix/net.py:800-809` | No handle and nothing to cancel, as on main. One check in the callback, `:514-516`, the same `not in ... domains` test that `qubesvm.py:1551` and `dispvm.py:1157` use. `qubes/app.py` is not touched. |
| 6 | The same four-exception tuple is caught and logged in two places. Both messages repeat the qube's name, which the per-qube logger already prints. | `qubes/firewall.py:571-581`; `qubes/vm/mix/net.py:788-798` | One `except`, in the `domain-load` handler, `qubes/vm/mix/net.py:788-791`. |
| 7 | `save()` wraps the event in `try`/`finally` to re-arm the timer, a second `finally` doing what the callback's `finally` does. | `qubes/firewall.py:638-641`, `:582-584` | Main's order is kept: fire the event, then schedule, `:552-553`. |
| 8 | `_schedule_expire()` adds branches main's scheduling never had: a missing event loop, a closed loop, a 10 ms pad. Each has its own test (see T6). | `qubes/firewall.py:591-596`, `:601` | Main's scheduling block, moved into the helper unchanged, `:563-569`. |

No loop over domains is repeated in the PR's non-test code.

## Tests

| # | Repeated in #999 | Where (cbb0d313, `qubes/tests/firewall.py`) | In the revision |
|---|---|---|---|
| T1 | A second test class builds a whole `qubes.Qubes` store with five qubes, although `TC_10_Firewall` already has `TestVM`, `TestApp` and `TestVMM` for exactly this. | `:633-1070` (438 lines; setup `:638-701`) | Three tests in `TC_10_Firewall` on the existing helpers, `qubes/tests/firewall.py:624-675`, and one for the handler in `qubes/tests/vm/mix/net.py:410-427`. |
| T2 | The QubesDB spy is built three times. | `:776-781`, `:817-822`, `:945-948` | Not needed: the tests check the `firewall-changed` event, which is what updates QubesDB. |
| T3 | `_online_patches()` returns an `ExitStack` and seven patches; the same three lines enter them in three tests. Two of the patches are applied again by hand elsewhere. | `:732-769`; `:784-787`, `:825-828`, `:950-953`; `:869`, `:873` | Not needed: `TestVMM.offline_mode = False` is enough. |
| T4 | `qubes.firewall.datetime` is mocked three times with the same four lines. | `:829-833`, `:878-884`, `:1058-1062` | No clock mock. The new tests use rules that have already expired, so the timer is due at once. |
| T5 | The `/qubes-firewall/<ip>/` filter and the "file has no `expire`" check are each written twice. | `:791-797`, `:849-855`; `:798-799`, `:856-857` | One check of the saved file, `:651`. |
| T6 | Tests mirror the implementation: 10 assertions on the private `_expire_timer`, 8 direct calls of `_on_expire_timer()`, one test for the tuple `_expire_rules()` returns, one for the event-loop guards of row 8. | `:807`, `:809`, `:839`, `:890`, `:912`, `:925`, `:986`, `:991`, `:1015`, `:1040`; `:841`-`:1039`; `:1043-1069`; `:968-991` | Tests check behaviour: the rule is gone, the event fired, the file was rewritten. One test calls the private callback, for the removed-qube case (`:667-675`). |
| T7 | `TestApp` and `TestVM` gain `domains` (a set), `name` and `log`; one test then swaps `domains` for a list. `asyncio.set_event_loop(self.loop)` is called although `QubesTestCase.setUp` does it. | `:51`, `:56`, `:60-61`, `:1003`; `:585`, `:640` | `TestVM` sets `self.app.domains = [self]`, `:55`. Nothing else. |

## What stays

`test_006_auto_expire_rules` on main never ran the timer. It passed the monotonic `loop.time() + 5` as a UNIX
timestamp (a 1970 date), ran in offline mode (no timer) and compared `fw.rules` with the very list it had
assigned. The PR fixed that and the revision keeps the fix in three changed lines (`:579`, `:589`, `:593`).

## Size

| | #999 at cbb0d313 | Revision b9dea620 |
|---|---|---|
| Whole diff | 589 added, 26 removed, 4 files | 111 added, 14 removed, 4 files |
| Code (`qubes/firewall.py`, `qubes/vm/mix/net.py`, `qubes/app.py`) | 136 added, 24 removed | 32 added, 12 removed |
| Tests | 453 added, 2 removed | 79 added, 2 removed |
| New methods in `Firewall` | 5 (`_load_rules`, `_nearest_expire`, `_on_expire_timer`, `_schedule_expire`, `close`) | 1 (`_schedule_expire_rules`) |
