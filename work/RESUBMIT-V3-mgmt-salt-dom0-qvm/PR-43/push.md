# push.md: QubesOS/qubes-mgmt-salt-dom0-qvm#43 (pr-revision)

One commit that replaces the PR's only commit, plus a new title and body. Nobody asked for a change, so there is no reply.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm/pull/43 |
| head branch | `fix/prefs-devices-test-mode` on the fork `faycalbaklouti/qubes-mgmt-salt-dom0-qvm` |
| base | `main`, upstream `763d186277bb74a7e5d1c6bcfbf1e7ca39400591` (`git ls-remote`, 16 Dec 06:4xZ, `logs/ls-remote.txt`), which is also the commit's parent |
| PR head seen | `35d4876ae5dff75d068c728179f7174fc5d16093` (`git ls-remote` and the GitHub snapshot of 05:11Z) |
| new commit | `54b10f48d7efcfc1f122a2c2a2271549c1b4a8ad`, unsigned, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers |
| tree | `65339009055818925b67394832acd5e64028e660`, the tree of the clean shape round (`COUNCIL/RESUBMIT-V3-mgmt-salt-dom0-qvm-PR-43/round-3/TREE.txt`). It differs from `35d4876`'s tree `ab09c9f9` only in `__opts__.get('test')` becoming `__opts__['test']` (6 lines) |
| bundle | `qubes-mgmt-salt-dom0-qvm-43-v3.bundle` (sha256 `49d45b549206dd2f0256ec7974b6e8866891e314ab70e792fadcf895d922bb94`): `refs/heads/fix/prefs-devices-test-mode` at `54b10f4`, prerequisite `763d186`; checked in a fresh clone of upstream (`logs/bundle-verify.txt`) |
| title | `title.txt`: `Honor test mode in qvm.prefs and qvm.devices [bug:mid]` (was `qvm: honor test mode in qvm.prefs and qvm.devices [bug:mid]`) |
| body | `body.md`, which replaces the whole description; replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/13f990f7e995180d201cd90452e46255da708eeb/proofs/QubesOS__qubes-mgmt-salt-dom0-qvm__pr-43-test-mode/README.md with the proof permalink |

Before the push, check that nothing moved:

```
git ls-remote https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm refs/pull/43/head   # still 35d4876ae5dff75d068c728179f7174fc5d16093
git ls-remote https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm refs/heads/main     # still 763d186277bb74a7e5d1c6bcfbf1e7ca39400591
```

Also check that #43 has no comment, review or label by anyone else (none in the snapshot of 16 Dec 05:11Z; PR `updatedAt` 2026-12-13T01:56:27Z). If `main` moved and touched `_modules/ext_module_qvm.py`, or a maintainer commented, hold the item.

The push: sign the one commit with the same tree and message, then push it with `--force-with-lease=refs/heads/fix/prefs-devices-test-mode:35d4876ae5dff75d068c728179f7174fc5d16093`. After the push, `git rev-parse HEAD^{tree}` on the branch must be `65339009055818925b67394832acd5e64028e660`. Then set the title and body in place, with no comment.
