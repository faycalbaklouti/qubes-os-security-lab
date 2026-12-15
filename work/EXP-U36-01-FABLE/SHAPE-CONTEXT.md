# Shape review context (EXP-U36-01-FABLE)

Tree that would ship: 38f107f496626a5c92541174a4bcc3f8f54e8b49 (commit b5ea6354446a661dbafa12a846dcdcb6bfbd9f8a, one commit on QubesOS/qubes-core-admin `main` fb2b66d8a11b8d11ded97decce978ce9b18c6f28). The artifact fix.patch is that commit; its message ends with `Fixes QubesOS/qubes-issues#ISSUE_NUMBER`, which is filled with the issue number at posting time without changing the tree.

Checkout to read (the whole repository at that tree): /srv/lanes/EXP-U36-01-FABLE/work/qubes-core-admin, branch fix/active-template-pre-set. The base is checked out at /srv/lanes/EXP-U36-01-FABLE/work/qubes-core-admin-base. The add-ons that consume the state: /srv/lanes/EXP-U36-01-FABLE/work/qubes-core-admin-addon-whonix (qubeswhonix/__init__.py:277-287) and /srv/lanes/EXP-U36-01-FABLE/work/qubes-core-admin-addon-kicksecure (qubeskicksecure/__init__.py:68-77).

Written by: Claude Fable 5.2 (code and test); commit message revised by Claude Opus 5.5.

Evidence for this tree: unit tests fail on main with the new assertions and pass with the fix, and fail again with the two code files reverted; full suite and lint equal to main; installed as qubes-core-dom0 in dom0 of Qubes OS 4.4.1 (development): stock and reverted runs let a running qube get the new tags at once, the patched run does not; the must-keep-working list passed (CONTEXT-round2.md).

Known limit (PLAN.md): a property-pre-set:template handler that ran after AppVM's new handler and refused the change would leave active_template set to a value equal to template. No such handler exists today: DispVM's refusal runs before its call, DVMTemplateMixin's handler returns in every branch, no extension registers one.

Unit test runs on this tree and its variants (work/ci-logs/unit/, run again on 15 Dec 11:5xZ with neutral directory names): main 42 passed; main with only the test change 2 failed, 40 passed; this tree 42 passed; this tree with qubes/vm/appvm.py and qubes/vm/dispvm.py of main 2 failed, 40 passed.

style-check --kind shape on this tree:

```
INFO tree: 38f107f496626a5c92541174a4bcc3f8f54e8b49 (record this hash with the shape review; push only this tree)
WARN size: 31 changed non-test code lines (above 30 needs a written reason, C3.1)
INFO test-ratio: 8 test code lines for 17 non-test lines
INFO review-gap: no review to wait for (pass --last-review or --pr for a revision)
result: 0 failures, 1 warnings
```

The size WARN: 31 changed non-test lines, of which 17 are code; the rest are docstring text (8 added, 3 removed) and blank lines around the new function and handler.
