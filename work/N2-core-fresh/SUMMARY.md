# Lane N2 summary: fresh upstream Qubes core commits (12 December 2026)

The new upstream commits in `qubes-core-admin`, `qubes-linux-utils`, `qubes-desktop-linux-manager`, `qubes-fwupd` and `qubes-desktop-linux-i3-settings-qubes` introduce no security bug. I found one documentation-only regression and one low concern about log volume. Details and evidence for every commit are in `review.md`; machine-readable results are in `results.json`.

## What I found

| Item | Verdict | Tier | Impact |
|---|---|---|---|
| `qubes-core-admin` `release4.3` `a1bc31ab` (pylint 4.2 cherry-pick) | BUG, docs only | harness | The cherry-pick deleted the header and first five rows of the power-state table in the `get_power_state()` docstring. Compiled code of all five touched files is identical before and after. No security or functional impact. |
| `qubes-core-admin` `main` `e26d1027` (traceback for ProtocolError) | CONCERN, low | harness | A failed call that any qube may make (`qubes.NotifyUpdates`, `qubes.NotifyTools`, `qubes.FeaturesRequest`) now logs 10 to 16 lines in dom0 instead of 1. No attacker-controlled text in the traceback. No security impact demonstrated. |
| All other commits (17) | CLEAN | harness or source reading | See the table in `review.md`. |

The device_id validation (`bd795263`, `60e9f9a9`) has no bypass that I could find: of 237,637 identities tried on the real code, the only one accepted without surviving the round trip is the empty string, which no device class produces. Attach and Assign act only on the identity named in the payload, before and after. The new error is raised before the permission event but reveals nothing useful.

The U2F policy page (`a8d226d9`) does not write policy broader than what is selected: 32 selection combinations plus the disabled case, evaluated with the real qrexec policy parser, gave no unexpected allow.

The fwupd `--whonix` fix (`ea046ed4`) keeps the integrity chain (LVFS PKCS#7 signature, metadata, SHA-256, archive) unchanged and fails with an error, not a clearnet fallback, when `sys-whonix` is down.

## Things the orchestrator may want to act on

1. The PCI `permissive=False` fix (`2ae2cf76`, our #1009) is on `main` only. `release4.3` `a1bc31ab` still has the old template, and so do R4.3 installs. Advisory 42 should say so. None of the other eight core-admin fixes is on `release4.3` either; the lifecycle-waiter bug never existed there.
2. The `release4.3` docstring regression has a ready one-hunk restore in `proposed/core-admin-release4.3-restore-get_power_state-docstring.diff`. I would not open a PR for it alone.
3. No open PR of ours conflicts with or is made redundant by these commits (`our-prs-mergeable.json`, GitHub `mergeable: true` for all 18).

## Evidence tiers and limits

Everything is harness tier (upstream code under pytest, ASan/UBSan, docutils, jinja2, on the AWS host) or source reading. Nothing was tested live: the reviewed core-admin code is `main`, which the 4.3.2 lab does not run, and one read-only dom0 query returned no output. The Ansible playbook and the i3 binding were not executed.

## Files (under `/srv/qubes-lab/runs/completion-20261212/N2-core-fresh/`)

- `review.md`: one section per commit.
- `results.json`: verdicts, refs, evidence paths.
- `our-prs-mergeable.json`: GitHub mergeable state of our open PRs in these repos.
- `harness/`: the harness scripts. `logs/`: their output, pre and post.
- `diffs/`: the reviewed commits. `src/`: `git archive` exports of the pre and post trees.
- `proposed/`: the docstring restore diff.
