# OPS-RESUBMIT-APPLY

Internal tooling, not a submission: `resubmit_apply.py` applies a pre-judge verdict to one reworked PR (checks,
signed rebuild of the approved tree, force-with-lease push, one PATCH of body and title, done or held marker).
Nothing was pushed, posted or queued; no real queue item was touched.

| file | what |
|---|---|
| `resubmit_apply.py` | the tool (standard library only) |
| `test_resubmit_apply.py` | 28 pytest cases with stand-ins (bare repos, temp GPG key, local GitHub stub) |
| `pytest-output.txt` | `28 passed` |
| `README.md` | usage, every check, files read and written, configuration, operator notes |

For the orchestrator before installing:
- Run one `--dry-run` on the workstation first. Signing goes through the workstation's own git/GPG setup (split
  GPG), which the tests can't cover.
- Stale `held/<id>.md` markers block items. For example, `held/RESUBMIT-CODE-core-admin-w2b-1018.md` predates
  the item's current version and has to be moved deliberately.
- The `JUDGE-QUEUE/verdicts/` directory does not exist yet. The pre-judge lanes create it.
- Pre-judges should count bot comments in `last_other_activity_seen`, because the tool holds on any newer
  non-faycalbaklouti activity. The 24-hour rule for pr-revision ignores accounts of type Bot.

A bug the tests found and that is now fixed: when the fork branch already held the bundle's base, `git bundle
verify` passed at depth 50 while upstream's shallow history had no merge base. Deepening now continues until both
hold. A guard also refuses to re-sign commits not authored by our address.

No style-check run applies: no submitted text was written. The skills qubes-code-quality and
qubes-description-quality were not loaded, because this work touched no Qubes repository and wrote no submitted
or user-facing text.

## Model record

| step | model |
|---|---|
| design, code, tests, README | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, this lane's only model; no refusal fallback answered) |
