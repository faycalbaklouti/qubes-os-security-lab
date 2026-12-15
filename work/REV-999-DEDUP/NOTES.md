# Review notes for the revision of QubesOS/qubes-core-admin#999

Written before and while the code was rewritten (qubes-code-quality C0.1, C1.2, C1.4, C3.1). The revision is commit
`b9dea620aa5313c03e1ee24a959e08c4feabbf35` on main `54618967645f712a6cab3f412b29584d8a2a75d1`.

guide read: qubes-core-admin 2026-12-14 15:19 UTC (`references/repos/qubes-core-admin.md` e20b9509 and
`references/families/core-admin.md` 657e667a). The guide was installed on this host at 15:17 UTC, after the commit was
written (13:05 UTC, test file amended 14:49 UTC, message amended 15:41 UTC). So the commit was checked against it
afterwards. The result is in "Checked against the repository's guide" below.

skills loaded: qubes-code-quality 2fd6207f, qubes-description-quality 3e31c4ef, 2026-12-14 15:19 UTC (their
earlier versions at 14:41 UTC, before the edit of 14:49 UTC); clear-human-communication a9195c2c and
qubes-submission-council 9fbe42c1, 14:42 UTC.

## What the change does, in one sentence

Rules loaded from `firewall.xml` or cloned into a disposable now get the same expiry timer that `Firewall.save()`
already starts, so the net qube stops enforcing a temporary rule when it ends; a maintainer would choose this
because it reuses `save()` for everything and adds one small helper.

## Owner note

1. Owner: `qubes.firewall.Firewall`, in qubesd. Its `save()` drops expired rules, fires `firewall-changed` and arms
   the expiry timer. The net qube only enforces what its QubesDB holds, and QubesDB entries carry no expiry time,
   so the fix belongs where rules enter qubesd's memory.
2. Existing helpers: `Firewall.save()` (`NetVMMixin.on_firewall_changed` then rewrites the net qube's QubesDB),
   `Expire.expired` for the expiry test, main's `loop.call_later()` block, and `if self not in self.app.domains`,
   which is how core-admin skips work for a removed qube (`qubesvm.py:1551`, `dispvm.py:1157`). Tests use the
   guide's fixtures, `TestVM` and `TC_10_Firewall` in `qubes/tests/firewall.py`.
3. Siblings: rules enter memory in three ways. `save()` (Admin API `admin.vm.firewall.Set`), `load()` (lazy
   `vm.firewall`, so after a qubesd restart nothing loads it) and `clone()` (`DispVM.__init__`). Only `save()`
   scheduled the timer. `internal.SuspendPost` in our #1036 is a fourth caller and uses `save()` too.
4. Places this patch will change: `Firewall.clone()`, `Firewall.load()`, `Firewall._expire_rules()`,
   `Firewall.save()`, the new `Firewall._schedule_expire_rules()` and the new `NetVMMixin.on_domain_load_firewall`.
   The earliest expiry is computed and the timer armed in one place, the new helper. `clone()`, `load()` and
   `save()` call it.

## What the maintainer asked for

Asked for: one place that removes expired rules and no code copied from `save()`; the firewall always loaded on
`domain-load`, without a pre-check; less duplication in the PR as a whole (status room, 14 Dec).

Not asked for, and why each is still in the diff:

- `clone()` scheduling. It has been the PR's subject since it was opened, and issue #11319 names
  `Firewall.clone()` in its cause and in its expected behaviour.
- The removed-qube check in the timer callback. Forced: disposables now have timers and are usually removed before
  their rule expires.
- The `except` in the `domain-load` handler. Forced by loading every firewall at start, which must not stop qubesd.
- The edit of the existing `test_006_auto_expire_rules`. Forced: main's version fails once `save()` drops expired
  rules from `self.rules` (`logs/probe-test006.txt`, first case).

Nothing else is in the diff.

Marek's review of 11 Dec asked for two things: no repeated passes and no code copied from `save()`, with expired
rules removed from `self.rules` (https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892618763); and
to "simply always load firewall on domain load"
(https://github.com/QubesOS/qubes-core-admin/pull/999#discussion_r4892909983). The revision does both.
His sketch had `_expire_rules()` return what expired for callers to act on. In the revision there is only one
caller left that acts (`save()`), so the removal sits in `save()`'s existing loop and `_expire_rules()` stays the
timer callback it is on main. The reload in that callback dates from Marek's 5e89b232 (2018), which compared the
reloaded rules with the old ones before saving. donoban's 39d904ea removed the comparison ("calling save() is safe
and probably lightweigth"), and since then the callback just reloads and saves.

## Why each hunk is there

| Hunk | Reason |
|---|---|
| `Firewall.clone()`: call `_schedule_expire_rules()` | A disposable's cloned rules had no timer. |
| `Firewall.load()`: call `_schedule_expire_rules()` | Rules read from `firewall.xml` after a qubesd restart had no timer. |
| `Firewall._expire_rules()`: no `self.load()` | A disposable has no `firewall.xml`, so reloading would replace its cloned rules with the default "accept" rule. With `load()` scheduling, it would also add a timer at every expiry. |
| `Firewall._expire_rules()`: return if the qube is no longer in `app.domains` | A disposable is usually removed before its rule expires; `save()` would then fail on the removed directory and log an exception. Main has the same problem for any removed qube with a pending rule (seen in the live run). |
| `Firewall.save()`: keep only unexpired rules in `self.rules` | The helper schedules for the earliest expiry of all rules, including ones that expired while qubesd was down, so those are handled at once. If `save()` left expired rules in memory the timer would re-arm forever. |
| `Firewall._schedule_expire_rules()` | Main's scheduling block moved out of `save()` so the three callers share it. `min()` replaces the bookkeeping in `save()`'s loop. |
| `NetVMMixin.on_domain_load_firewall` | `vm.firewall` is lazy. Without this nothing loads it after a restart and no timer is armed. The `except` is there because a `firewall.xml` that cannot be loaded must not stop qubesd from starting. |
| `TestVM`: `self.app.domains = [self]` | The callback now looks the qube up in `app.domains`. |
| `test_006_auto_expire_rules` | It never ran the timer (offline mode, `loop.time()` as a UNIX timestamp, list compared with itself). It has to change because `save()` now drops expired rules from `self.rules`. |
| `test_008`, `test_009`, `test_010` | `load()` schedules, `clone()` schedules, a removed qube is left alone. |
| `test_190_domain_load_firewall_broken` in `tests/vm/mix/net.py` | The handler runs on `domain-load`: a `firewall.xml` that cannot be loaded gives a warning there, and using the firewall still fails. |

## Why the broad `except` in the handler

Loading a damaged `firewall.xml` raises five different exception types (`logs/probe-semantics.txt`):
`lxml.etree.XMLSyntaxError` (empty or truncated file), `qubes.exc.QubesVMError` (unsupported version, for example
an R3 file now that main dropped that loader), `ValueError` (bad values), `qubes.exc.QubesValueError` (bad comment)
and `TypeError` (no `<rules>` element). Missing one of them would stop qubesd from starting. Main has the same
`except Exception:  # pylint: disable=broad-except` idiom where one qube's failure must not break a global step
(`app.py:1915`, `qubesvm.py:1885`).

## Must keep working (checked live before and after, see the proof)

1. A temporary rule ends on time when qubesd is not restarted (the `save()` path).
2. A rule that is still valid survives a qubesd restart and keeps applying until it expires.
3. Permanent rules apply at once; `qvm-firewall reset` works.
4. A qube gets its rules when it starts.
5. Removing a qube or a disposable with a pending temporary rule leaves no error behind.
6. qubesd starts when one qube's `firewall.xml` cannot be loaded; `qvm-firewall` on that qube still reports the error.
7. The whole unit suite fails only where main fails in the same container.

## Size

44 changed lines outside tests (32 added, 12 removed), down from 160. That is above the 30-line mark, so: the fix
needs three call sites, one helper (four of its lines are main's unchanged scheduling code), the callback change
and the `domain-load` handler with its error path. I looked for a 1-5 line fix. Calling `save()` straight from
`load()` and `clone()` does not work: a new disposable has no directory yet when its rules are cloned, and every
qubesd start would rewrite `firewall.xml` files.

## Repeated expressions, base and head

Counted with a regular expression in `qubes/firewall.py` (first seven rows) and `qubes/vm/mix/net.py` (last three),
on main `54618967` and on the commit.

| Expression | On base | On head | Reason when head is higher |
|---|---|---|---|
| expiry test `expire.expired` | 4 | 4 | |
| earliest expiry computed | 1 | 1 | |
| timer armed, `call_later(` | 1 | 1 | |
| `firewall-changed` fired | 1 | 1 | |
| `firewall.xml` path built | 2 | 2 | |
| `for rule in self.rules` | 1 | 2 | The second is the `min()` in the helper. `load()` and `clone()` don't go through `save()`'s loop, so the helper reads the list itself. |
| removed-qube check | 0 | 1 | Disposables now have timers and are usually removed before their rule expires. |
| `except Exception` | 0 | 1 | Five exception types can come out of a damaged `firewall.xml`, and qubesd must still start. |
| `domain-load` handlers | 1 | 2 | The existing one checks for netvm loops and returns early without a net qube. |
| `qubes.firewall.Firewall(self)` | 1 | 1 | |

`self.load()` inside the class went from 2 to 1: the timer callback no longer reloads the file.

## Checked against the repository's guide

`style_check.py` (0b9633cb) with its linguistic detectors, on the commit message, the tree and the two planned
texts. The full output is `logs/style-check.txt`.

| Check | Result |
|---|---|
| `--kind commit-msg` | 0 failures, 1 warning (`prefix`) |
| `--kind shape` on tree `66e8a93b8dc23cb6823d4fa5112b6f765243a8ed` | 0 failures, 2 warnings (`size`, `old-tests`); test-ratio 57 test code lines for 16, review gap 24.0 h |
| `--kind pr-body` | 0 failures, 1 warning (`S6 long_sentence` on the model line); 291 visible words, reference 90 typical and 180 long |
| `--kind reply` | 0 failures, 0 warnings; 65 visible words with the disclosure |

One sentence per warning:

- `prefix`: kept. `git log -- qubes/firewall.py` has 11 subjects that start with `firewall:`, 8 of them by Marek,
  among them the two commits that added rule expiry (`firewall: skip expired rules`,
  `firewall: use asyncio's call_later instead of systemd to reload rules`).
- `size`: the reason is in "Size" above.
- `old-tests`: both lines are in `test_006_auto_expire_rules`, which had to change because main's version fails
  on the revised code. It passed `loop.time() + 5` as a UNIX timestamp, a 1970 date that `save()` now drops at
  once, and it assigned the list it later compares with (`logs/probe-test006.txt`).
- `S6 long_sentence` on `Models used: ...`: kept, because the model line has a fixed one-line form.

The detectors need spaCy, which this host does not have, so they first ran at 15:38 UTC from a virtualenv in the
lane's scratch. In the commit body they found two semicolons and one sentence with a long grammatical subject. Those were fixed by amending
the message only: the commit went from `8ec7b5cc` to `b9dea620` and the tree stayed `66e8a93b`. The PR text was
changed for the same kind of findings before it was checked in.

The `--last-review` time is Marek's remark in the status room, which is later than his last review on the PR
(11 Dec 19:37 UTC). Guide sections 2 to 5 against the commit: black and pylint clean, logging with arguments
through `vm.log`, tests in `TC_10_Firewall` and `TC_00_NetVMMixin` with the next free numbers, no packaging or
`version` change, one commit, subject in the imperative with a lowercase word after the prefix, issue line
`Fixes QubesOS/qubes-issues#11319` last. The body has 9 text lines, the repository's p90. One point differs from
the guide: "Catch specific exceptions". The handler catches `Exception`, for the reason given in "Why the broad
`except` in the handler".

## Decisions a reviewer might question

- Timers are not cancelled when a qube object goes away. Main never cancelled them either. A removed qube is
  handled by the check in the callback. The PR's handle and its five cancel sites were most of the duplication.
- When a disposable's cloned rule expires, `save()` writes the disposable's remaining rules to its own
  `firewall.xml`. Before, a disposable only had such a file if its rules were edited.
- A test process that loads the host's `qubes.xml` online (the integration tests do) now also schedules timers for
  qubes with temporary rules. On a test machine there are none.
- `save()` reads the rule list twice: its own loop, then `min()` in the helper. Main read it once, the PR three
  times. One pass would need the earliest expiry computed in `save()`'s loop and again for `load()` and `clone()`.
- The timer no longer picks up a `firewall.xml` edited by hand while qubesd runs; the next expiry writes the rules
  from memory. `admin.vm.firewall.Set` already writes the file from memory the same way.
- `test_006_auto_expire_rules` assigns `fw.rules = list(rules)`, where main had `fw.rules = rules`. With main's
  line the test's own `rules.pop(2)` also removes the rule from the firewall's list, so the last comparison is a
  list with itself. The test then still passes when `save()` keeps expired rules in `self.rules`
  (`logs/probe-test006.txt`, last case).
- The last assertion of `test_190_domain_load_firewall_broken` (using the firewall still fails) also passes on
  main's code. It is kept because the handler is the first place that catches a firewall load error: if it ever
  fell back to the default rules, a qube with a damaged `firewall.xml` would get "accept". With that change made on
  purpose, this assertion is the only one that fails (`logs/unit/arms/domain-load-defaults.txt`). The call is
  `vm.firewall.qdb_entries()` and not a bare `vm.firewall` because pylint checks this test file and reports a bare
  attribute statement as W0104.
- `test_010_auto_expire_removed_vm` calls the private callback directly. It is the only test that fails without
  the removed-qube check, and it checks two visible effects: no event and no file.
- No test loads a firewall through `domain-load` for a qube without `firewall.xml`. Loading without a file is
  `test_001_save_load_empty`, and the handler's call is covered by the broken-file test, which fails when the
  handler is removed (`logs/unit/arms/no-domain-load.txt`).
- A disposable's inherited rules are not written to disk, so they are lost at a qubesd restart. That is
  QubesOS/qubes-issues#11318 with our open PR QubesOS/qubes-core-admin#1000, not this change. Until it is fixed, a
  disposable that was created before a qubesd restart is not covered by this fix either.
