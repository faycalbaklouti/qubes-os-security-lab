# EXP-U36-01-FABLE-pr: held

- Reason (proof_step.py): publish_and_push.py failed: ror(retcode, process.args, | subprocess.CalledProcessError: Command '['python3', '-B', '/srv/qubes-lab/tracker/verification/maintainer-triage/secret_scan.py']' returned non-zero exit status 1. |  | rc 1 |  | push failed; uncommitted proof staging rolled back (or tell the orchestrator if a local commit exists)

- Orchestrator 2026-12-15 14:4xZ: the proof folder is already published at 9f1cb76a (the issue shares it), and publish_and_push.py now reports that commit instead of failing. Release this hold once the issue is posted and finalize.sh issue <N> has filled pr.md.

- Released 2026-12-15 15:1xZ by the orchestrator: issue #11418 is posted, finalize.sh issue 11418 ran, and the manifest now has the executor fields.
