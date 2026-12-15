# Finding 01: review of the patch from a maintainer's point of view

Reviewer: lane EXP-U27-ver (did not write the original patch). Reviewed: EXP-U27's commit eda02065
(`finding-01/patch/0001-api-internal-expire-temporary-firewall-rules-after-r.patch` in the EXP-U27 lane dir)
against qubes-core-admin `main` e4f81ba1 and against the open PR QubesOS/qubes-core-admin#999 (head cbb0d313).

## What the original patch does

In `internal.SuspendPost`, before the qubes are resumed, it loops over the domains, takes the cached
`vm._firewall` and, when a rule has `expire=`, calls the private `Firewall._expire_rules()`.

## Problems found

1. **It breaks silently when #999 merges.** On `main`, `_expire_rules()` is `load()` + `save()`. #999 (ours,
   under review by marmarek) turns it into a helper that only removes expired rules from `self.rules` and
   returns `(expired, nearest_expire)`; it no longer saves, updates QubesDB or re-arms the timer. The two PRs
   touch different files, so git reports no conflict, and the patch's unit test mocks `_expire_rules`, so CI
   stays green in either merge order. After both merge, the resume hook would do nothing useful. EXP-U27
   saw this and kept a second variant for #999's head ("whichever lands second needs the matching variant");
   that leaves the merge order as a trap for the maintainer.
2. It calls a private method of another module and reads the private `_firewall` attribute, each with a
   pylint exemption.
3. `_firewall` is only set for qubes whose firewall was used since qubesd started.

## Revised patch (this lane)

Commit `api/internal: drop expired firewall rules on resume` (`d66a54e6`) on `main` e4f81ba1
(`finding-01/patch/`, bundle included; it cherry-picks cleanly onto v4.3.53, `release4.3` and #999's head):

```python
        for vm in self.app.domains:
            if isinstance(vm, qubes.vm.adminvm.AdminVM):
                continue
            if not isinstance(vm, qubes.vm.LocalVM):
                continue
            try:
                if any(rule.expire for rule in vm.firewall.rules):
                    vm.firewall.save()
            except Exception as e:  # pylint: disable=broad-except
                vm.log.warning("Failed to expire firewall rules: %s", str(e))
```

- It only uses the public `vm.firewall` and `Firewall.save()`. `save()` skips expired rules, fires
  `firewall-changed` (the net qube's QubesDB is rewritten) and sets the timer for the rules that remain, on
  `main` and on #999's head alike. So the fix does not depend on #999 and is safe in either merge order.
- The two `isinstance` lines are the ones every other loop of `suspend_pre` and `suspend_post` starts with; they
  skip dom0 and remote qubes, which have no firewall. A first form of this commit (`0160c2c9`, package
  4.3.53-2.u27v) used `getattr(vm, "firewall", None)` instead. That only hid the fact that the test helper's
  mock qube has no firewall, the kind of workaround the maintainers ask to solve in the test code. The final
  form gives `create_mockvm()` a firewall (one line) and keeps production code plain.
- Loading every qube's firewall here matches marmarek's review remark on #999 ("It's okay to simply always
  load firewall on domain load").
- The broad `except` is deliberate and has a precedent a few lines above in `suspend_pre`. Every qube's
  `firewall.xml` is read at resume, and no error for one qube may leave all qubes paused after a wake-up
  (checked live with an unparsable file, see the proof's must-keep-working list). The planned PR text says so.
- Placement before the resume loop is kept from EXP-U27's second version, with their ordering assertion
  in the unit test.

## Checks

| Check | Result | Log |
|---|---|---|
| `qubes.tests.api_internal` on `main` + only the new test | 1 failure (the new test), 4 pass | `finding-01/proof/checks/build.log`, arm 1 |
| the same with the fix | 5 pass | arm 2 |
| `qubes.tests.firewall` with the fix | 55 pass, 2 expected failures | arm 2b |
| fix on v4.3.53 (tree of the lab package) | 4 pass | arm 3 |
| #999's head + only the new test | 1 failure | arm 4 |
| #999's head + the fix | 5 pass | arm 5 |
| real `Firewall` object, fake VM: expired rule dropped, valid one kept, `firewall-changed` fired, timer re-armed, on `main`, v4.3.53 and #999's head | pass on all three | `finding-01/proof/checks/real-save-check.log` |
| built RPM against the signed stock RPM | only `qubes/api/internal.py`, its test, one man page and `.pyc` files differ; scriptlets and requires identical | `finding-01/proof/checks/cmp-rpm.txt` |
| `black --check -l 80` on the two changed files (black 26.12.0) | unchanged, like the parent tree | `logs/lint-f1.log` |
| `pylint` with the repository's `.pylintrc`, called as in `.gitlab-ci.yml`, on the two changed files (pylint 4.2.0) | 10.00/10, no message, like the parent tree | `logs/lint-f1.log` |

## Points EXP-U27 left for this review

- "A public Firewall method instead of `_expire_rules()`": done, the hook calls `save()`.
- "`isinstance` AdminVM skip instead of `getattr`": done in the final form, with the same two `isinstance`
  lines as the neighbouring loops; the test helper's mock qube got a firewall instead.
- "Ask for the larger change that also closes the residual window (resume net qubes first and wait for
  qubes-firewall)": not in this PR. It changes the resume order for every qube and needs an acknowledgement from
  the firewall qube that does not exist as an interface today. The planned PR text names the window and leaves
  the question to the maintainer.
- QubesDB writes for a paused qube. The hook writes the new rule set while the firewall qube is still paused.
  qubesdb-daemon queues what the 4096-byte vchan ring cannot take (`daemon/db-cmds.c`,
  `write_vchan_or_client()`), so qubesd is not blocked. Checked live with an 82-rule client
  (`runs/patched-long-rule-list-labB/` in the proof, made with the first form of the commit; the two calls are
  the same in both forms).

## Other designs considered

- Fold the change into #999: rejected, it would grow a PR that is under review.
- Stack it on #999: not needed once the hook only calls `save()`.
- Cap the timer delay (re-check at least once a minute): fits only on top of #999's refactor, leaves the
  rule for up to the cap after a resume, but would also cover wall-clock steps. A question for the
  maintainer, noted in the planned PR text.
- Resume net qubes first and wait for `qubes-firewall` before the other qubes: a larger change to the resume
  path; it would remove the short window in which the just-resumed firewall qube still applies the update.

## Not covered by the patch

- A wall-clock step while a temporary rule is active (EXP-U27's one clock-back run); no security claim was
  made for it and none is made here.
- After the resume the firewall qube still needs its usual time to apply the QubesDB update.
