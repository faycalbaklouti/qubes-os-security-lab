<!-- copy of the build host's /srv/lanes/REV-999-DEDUP/out/DUPLICATION.md as written 2026-12-14 11:59 UTC by lane REV-999-DEDUP (Fable 5.2); reused, not re-derived -->
# Duplication in QubesOS/qubes-core-admin#999 (head cbb0d313)

Marek pointed to "the amount of duplication" in #999 (status room, 14 Dec 11:42 UTC). Line numbers below are
in the files at the PR head `cbb0d31331fbda6254abc3334a99444c07b8b0e8`. The right column says what replaces
each item in the revision.

Main already does almost everything the fix needs. `Firewall.save()` skips expired rules, fires
`firewall-changed` (which rewrites the NetVM's QubesDB) and arms a `call_later()` timer for the next expiry.
The bug is only that nothing arms that timer when rules enter memory another way: `load()` (qubesd start,
`vm.firewall` is lazy) and `clone()` (disposables). So the fix is one shared scheduling helper called from
`load()`, `clone()` and `save()`, plus loading the firewall on `domain-load`.

| # | Duplicated in #999 | Where (cbb0d313) | Revision |
|---|---|---|---|
| 1 | Two implementations of "earliest expiry": `_nearest_expire()` and the `nearest_expire` bookkeeping inside `_expire_rules()`. `load()`/`clone()` use one, `save()` the other. | `qubes/firewall.py:517-522`, `:530-545`; callers `:484`, `:508`, `:614` | One `min()` in `_schedule_expire_rules()`, used by all three callers. |
| 2 | Two expiry predicates: `_expire_rules()` compares `rule.expire.datetime <= now` itself instead of using `Expire.expired`, and `Expire.expired` was changed from `<` to `<=` to match it (a behaviour change the bug doesn't need). | `qubes/firewall.py:537`, `:244` | `save()` drops rules with the existing `rule.expire.expired`; `Expire` is untouched. |
| 3 | The timer callback `_on_expire_timer()` redoes `save()`'s job: it drops rules, then either calls `save()` or fires `firewall-changed` itself, and its `finally` re-arms the timer that `save()` also re-arms. | `qubes/firewall.py:550-584` (event `:570`, re-arm `:582-584`) vs `:639-641` | The callback `_expire_rules()` only checks the qube still exists and calls `save()`. One place fires the event, one helper arms the timer. |
| 4 | `load()` split into `load()` + `_load_rules()` so the callback can re-read the file without scheduling. Re-reading duplicates the rules already in memory and needs a `has_file` branch, because a disposable's cloned rules have no file. | `qubes/firewall.py:486-508`, `:557-570` | No split, no re-read. The callback works on the rules in memory, so a disposable keeps its cloned rules. (Main's `self.load()` in the callback would turn a disposable's rules into the accept-all default once clone() arms a timer.) |
| 5 | One timer handle cancelled from five places: `Firewall.close()` called by `_schedule_expire()`, `_on_expire_timer()`, `Qubes.on_domain_deleted`, `NetVMMixin.on_domain_remove_from_disk_net`, `NetVMMixin.close()`. Removing a qube passes both domain-delete and remove-from-disk. The callback also checks `vm in app.domains` twice. | `qubes/firewall.py:604-608`, `:588`, `:552`, `:553`, `:583`; `qubes/app.py:1995-1996`; `qubes/vm/mix/net.py:801-808` | No handle and no cancellation plumbing (main never cancelled these timers either). One `if self.vm not in self.vm.app.domains: return` in the callback, the same test `DispVM.cleanup()` uses, so a removed qube's timer does nothing. `qubes/app.py` is no longer touched. |
| 6 | The same 4-exception tuple caught and logged twice, once in the callback and once in the `domain-load` handler (the message repeats the qube name the per-qube logger already prints). | `qubes/firewall.py:571-581`; `qubes/vm/mix/net.py:786-798` | One catch, in the `domain-load` handler only, so a broken `firewall.xml` can't stop qubesd from starting (it stays an error on first use, as on main). |
| 7 | `_schedule_expire()` guards against a missing or closed event loop and adds 10 ms to the delay. Main's `save()` never needed either; the guards exist for test mocks. | `qubes/firewall.py:589-601` | Main's scheduling block, moved out of `save()` unchanged. A callback that fires a few ms early is harmless: `save()` keeps the rule and re-arms for the remainder. |
| 8 | Tests: `TC_11` (~440 lines) repeats its setup: QubesDB spy built 3 times, an `ExitStack` with 7 patches applied 3 times, `qubes.firewall.datetime` mocked 4 times, the `/qubes-firewall/<ip>/` filter written twice, "file has no `expire`" asserted twice. Two cases test the defensive branches from item 7, one tests the private tuple returned by `_expire_rules()`, and many assert on the private `_expire_timer`. | `qubes/tests/firewall.py:633-1069` (spy `:777`, `:818`, `:945`; patches `:784`, `:825`, `:950`; datetime `:829`, `:878`, `:1058`; filter `:791`, `:849`; expire `:798`, `:856`) | Four short tests in `TC_10_Firewall` on the existing `TestVM` (load, clone, removed qube, plus the fixed `test_006`), and one in `qubes/tests/vm/mix/net.py` for `domain-load`. They check behaviour (rules dropped, `firewall-changed` fired, file rewritten) with already-expired rules, so no sleeps and no clock mocks. |
| 9 | `TestVM`/`TestApp` gain `name`, `log` and a `domains` set, and one test then swaps `domains` for a list. | `qubes/tests/firewall.py:48-61`, `:1003` | `TestApp` gets a `domains` list holding its `TestVM`, nothing else. |

`test_006_auto_expire_rules` on main never exercised the timer: it passed the monotonic `loop.time() + 5` as an
epoch timestamp (a 1970 date, so the rule was expired from the start), ran with `offline_mode = True` (no timer)
and aliased `fw.rules` to the list it compared against. #999 fixed that and the revision keeps the fix, because
`save()` now drops expired rules from `self.rules` and the old assertions would compare against the dropped rule.
