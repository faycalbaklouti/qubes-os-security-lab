# REV-263-MARMAREK-20261220: lane notes

Lane on aws2, model Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`, `lane.conf`: anthropic/claude-opus-5-5 max; Fable unavailable at start, family.note).

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-maintainer-review, qubes-submission-council 2026-12-20T20:27Z
guide read: qubes-core-qrexec 2026-12-20T20:27Z

## State check (20:27-20:31Z)

- GITHUB-SNAPSHOT taken 2026-12-20T18:17:34Z: PR open, head `b21d985c14713a1fe88fc6149beb3d53b4702e38` (tree `ce404c673990757b8aa7b1de00735face6451a8a`), base `main`, updatedAt 14:32:41Z.
- Live anonymous API at 20:30Z: same head, updated_at 2026-12-20T14:32:41Z; reviews: only 6430709835 (marmarek, CHANGES_REQUESTED, empty body, commit b21d985); review comments: only 4993427594 (marmarek, parser.py line 849, no reply); issue comments: only codecov. Nothing after his review, and we haven't answered.
- JUDGE-QUEUE: no item mentions 4993427594 or REV-263 (items, claimed, held, parked, prejudge, done checked). No duplicate.
- Upstream `main` is now `b36b251` (parulin, 19 Dec, "Enable nitpicky mode and fix warnings": docstrings and Sphinx markup only). The PR still merges onto it without conflicts (`git merge-tree --write-tree origin/main pr263` gives a tree, no conflict).

## Owner note (code skill C1.2)

1. Owner: `AllowResolution.execute()` in `qrexec/policy/parser.py`, dom0 policy engine. Its RemoteVM branch is the only place that builds `TRANSPORT_RPC+<target>+<service>` for the relay qube. `self.target` (= local `target`) is the resolved target; `target_info = request.system_info["domains"][target]` is its system-info entry.
2. Existing helper: `target_info["name"]`, set on every entry by `get_system_info()` (`qrexec/utils.py:171-176`, also adds `uuid:<uuid>` keys pointing to the same entry); `uuid_to_name()` does the same for `uuid:` strings.
3. Siblings: dom0 branch writes `target=dom0`; DispVM and default branches write `target={self.target}` for qrexec-daemon, which accepts a name or `uuid:...` and also gets `target_uuid=`. Only the RemoteVM branch hands the target to another qube's script.
4. Places this answer changes: none (see PLAN.md).

## What self.target holds, and why the PR passes the name

- `self.target` is `uuid:...` after `allow target=uuid:...` (`test_087_eval_override_target_uuid`) and when the caller gives `uuid:...` (`IntendedTarget.verify()` returns the value as given when it is a key of `system_info["domains"]`, parser.py:444-453). Prompt answers are names (`expand()` skips `uuid:` keys).
- The relay resolves RemoteVMs by name only: qubes-core-admin writes `/remote/<name>` into the relay's QubesDB (`qubes/ext/relay.py` L38-42 and L61-65, upstream main `fb2b66d8a11b8d11ded97decce978ce9b18c6f28`, checked against the API at 20:44Z), and the doc's `qubesair.SSHProxy` reads `qubesdb-read "/remote/$target"` (doc/qrexec-remotevm.rst, "Destination lookup").
- Live, 14 Dec, official 4.3.15-1 packages: a relay given `uuid:...` refused the call (`Request refused`, exit 126; tracker `proofs/QubesOS__qubes-core-qrexec__263/logs/live/1-official/uuid-target.txt`).

## Comparison run (aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636, 20:39Z)

Scratch harness `cases.py` (prints the `service=` line), on main `b36b251`, PR head `b21d985`, and PR head with `{self.target}` (scratch worktree, not a commit). Raw outputs in `evidence/`.

| # | Case | main | PR head | `self.target` |
|---|---|---|---|---|
| 1 | `ask`, caller `@default`, `test-remotevm1` picked | `@default` | `test-remotevm1` | `test-remotevm1` |
| 2 | `allow target=test-remotevm1`, caller names `test2-remotevm2` | `test2-remotevm2` | `test-remotevm1` | `test-remotevm1` |
| 3 | `allow target=uuid:<test-remotevm1>`, caller names `test2-remotevm2` | `test2-remotevm2` | `test-remotevm1` | `uuid:3d225b39-...` |
| 4 | `allow target=uuid:<test-remotevm1>`, caller names `test-remotevm1` | `test-remotevm1` | `test-remotevm1` | `uuid:3d225b39-...` |
| 5 | `allow`, caller gives `uuid:<test-remotevm1>` | `uuid:3d225b39-...` | `test-remotevm1` | `uuid:3d225b39-...` |
| 6 | `allow`, caller names `test-remotevm1` | `test-remotevm1` | `test-remotevm1` | `test-remotevm1` |

`python3 -m pytest -o 'python_files=*.py' qrexec/tests/policy/parser.py`: PR head 108 passed; with `{self.target}` 1 failed (`test_136_execute_remotevm_redirected_by_uuid`, relay gets `uuid:3d225b39-88e9-4696-8978-b27c1360e041`), 107 passed.

## The comment, and what was asked (code skill C6.3)

One sentence: marmarek asks whether line 849 should use `self.target`, as the non-remote branch does.
- Asked for: `self.target` in the transport service.
- Not asked for: a code comment, a rebase onto `b36b251`, test or body changes.
