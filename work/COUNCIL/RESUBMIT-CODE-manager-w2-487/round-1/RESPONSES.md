# Responses, RESUBMIT-CODE-manager-w2-487 round 1 (plan)

Author: Claude Opus 5.5 (code author for this resubmission; the PR's code was written by Claude Opus 5.5 in lane EXP-U14-VER-R2). Result of the round: blocking, 3 valid critiques: GPT 6.3 Astra (2 blocking, choice A), Gemini 4 Neon (3 blocking, choice B), Anthropic slot (answered by Claude Opus 5.5 after a provider fallback, the author's own model, 0 blocking, choice B). GPT and Gemini are the two families other than the author's.

Where the critics disagree (A or B), the maintainers' evidence decides, and it points to A (point 1). So the plan changes: the PR's `settings.py` change stays exactly as it is (option A), and only the tests and the commit message change. Test runs referred to below: `ctr-run/logs/e1-head-mutant.log` and `ctr-run/logs/unit-487-candA.log` in the lane folder (Fedora 44 container set up as the repository's GitLab CI job).

`git diff --shortstat` against `main` 55a87fe: PR head 2 files changed, 87 insertions(+), 7 deletions(-); candidate A 2 files changed, 91 insertions(+), 7 deletions(-). `settings.py` is byte-identical to the PR head (+10/-7); the 4 added lines are in the test and come from point 3 (a test gap reproduced by mutation).

## Blocking points

1. GPT 6.3 Astra: B shows a stored `False` as selected, while qubesd 4.3.54 and later reads it as off; `main` shows it unselected, so B changes visible behaviour beyond the bug.
   Accepted; choice changed from B to A. Evidence: qubesd reads the option as on only for `1`, `yes`, `true`, `on` since QubesOS/qubes-core-admin 2ae2cf76 (merged by marmarek into `main` and, as 11420daf, into `release4.3` 4.3.54); the libvirt template at `templates/libvirt/devices/pci.xml:2`. Real writers of `False`: Salt `pci_strictreset: true` (`options['no-strict-reset'] = not pci_strictreset`, qubes-mgmt-salt-dom0-qvm `_modules/ext_module_qvm.py:971`) and `qvm-device pci assign -o no-strict-reset=False`. marmarek's expected behaviour in QubesOS/qubes-issues#5554 is "Same devices are selected for `no-strict-reset`", that is, the devices qubesd applies it to. Reproduced: with candidate A's tests, the read rule reverted (which gives exactly B's tree, dd1be368) fails `test_606` because the dialog selects the device; A and `main` pass it.

2. GPT 6.3 Astra: dropping `test_606` removes that coverage, and its assert checks an internal list.
   Fixed in the test: `test_606` now asserts what the dialog shows (`not ... device_list.selectedItems()`), through the same helpers as `test_605`. It passes on `main` (nothing is ever selected there) and on A, and fails on B (point 1). It is a guard for the read rule, so it is not expected to fail on `main`; `test_605` is the one that fails on `main`.

3. Gemini 4 Neon: the mocked `Assigned` reply still carries the option during the second Apply, so the line that sets the option on reselect can be removed without failing the test; keep the check that nothing set the option after the first Apply.
   Accepted, reproduced: the PR head's tests pass with that line replaced by `pass` (mutant M1, `e1-head-mutant.log`). Fixed in the test: before the second dialog, the `Assigned` reply is set to the assignment without the option, as qubesd reports it after the first Apply. M1 now fails `test_605` (`unit-487-candA.log`). The check `no_strict_call not in qubesapp.actual_calls` after the first Apply stays.

4. Gemini 4 Neon: factual errors about `qubesadmin.utils.qbool`, the duplication count and the 4.3.53 argument.
   Accepted, corrected in PLAN.md and DECISION.md:
   - `qbool` exists in qubes-core-admin-client `main` (`qubesadmin/utils/__init__.py:224`), not in `release4.3` (python3-qubesadmin 4.3.36). It isn't used: it raises `QubesValueError` for any value outside its two lists, the empty string included, while qubesd takes every value outside `1/yes/true/on` as off; calling it while the devices tab is built would need a `try/except` to keep the window working, and the commit would no longer cherry-pick to `release4.3`.
   - Count corrected: the test for "the option is on" is in 1 place on `main` (truthiness) and in 1 place with A (qubesd's rule, same line). A replaces the rule; it doesn't add a place.
   - The 4.3.53 argument is dropped as the main argument; `main` targets qubesd with the new rule.
   Gemini's own choice was B with the `False` display recorded as a scope limit. Not followed, because of point 1: on the target branch B makes a stored `False` look like the weaker setting that qubesd no longer applies.

5. Gemini 4 Neon: the verification plan: pylint on a tree without generated files, `main` against the branch, the shape round on the final tree, the texts regenerated, role names.
   Accepted. `ctr-run/ci.sh` runs pylint in a fresh clone before `make ui res`, as the separate `checks:pylint` job does; the full suite, coverage report and pylint ran on `main` and on candidate A in one log (422 passed and 1 skipped on `main`, 424 passed and 1 skipped on A, pylint 10.00/10 on both). The patch round comes next, then the shape round on the final tree hash. The live run is repeated with this tree's change and a throwaway qube named by its role, and the proof README is written again for it; the PR body is written by the prose step from FACTS.md.

## Non-blocking points

- GPT: keep the port id, the removal, the recorded state, the test placement beside `test_604`, one commit, message from the final diff. Accepted, all as in candidate A.
- GPT: compare suites, include coverage and the screenshot job. Accepted: coverage is in the log; the screenshot job is run on the final tree.
- GPT: repeat the package runs, including multiple assigned devices. Package runs: accepted. Multiple devices: not done. The nested lab has one PCI device that no qube or dom0 needs (the SMBus controller); the others are dom0's disk controllers, its console and sys-net's network card. The comparison runs per device, so the count doesn't change it.
- GPT and Gemini, D0 points on PLAN.md: PLAN.md is internal and isn't posted; the commit message was checked with style-check; the PR body comes from the prose step.
- Gemini: put the recorded-state line right after the loop that writes the option. Rejected: it sits at the end of a successful Apply, as on the PR head. If removing another device fails, the next Apply writes the same option again for a toggled device (unassign and assign with the same value), which is harmless; moving the line changes no tested behaviour.
- Gemini: the `release4.3` cherry-pick claim. Accepted: checked again for the final commit and reported in FACTS.md.
- Anthropic slot: the case against A was one-sided. Accepted (point 1).
- Anthropic slot: reject D on size, not on qubes-manager#408. Accepted: D also needs `define_strict_reset_devices()` to clear the list it appends to.
- Anthropic slot: build the test on the fixture's `MockDevice(assigned=[(..., ["no-strict-reset"])])`. Rejected: `MockDevice.assignment_string()` writes `_{opt}='True'` only, so it can't produce the stored `False` that `test_606` needs; one helper builds both replies the same way.
- Anthropic slot: compare calls after the first Apply, or keep the original assert. The original assert is kept.
- Anthropic slot: revert each hunk on its own. Done: port id, removal, recorded state and read rule each fail a test when reverted; so does M1.
- Anthropic slot: lead the message with the reason that holds on `main`; update the texts. Message rewritten from the final diff; proof README written again; PR body by the prose step.
