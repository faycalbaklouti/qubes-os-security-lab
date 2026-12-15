# EXP-11352-ORDER-FABLE-comment-7695607994-edit: held

- Reason (proof_step.py): publish_and_push.py failed: ror(retcode, process.args, | subprocess.CalledProcessError: Command '['python3', '-B', '/srv/qubes-lab/tracker/verification/maintainer-triage/check_index.py']' returned non-zero exit status 1. |  | rc 1 |  | push failed; uncommitted proof staging rolled back (or tell the orchestrator if a local commit exists)

- Released 2026-12-15 by the orchestrator: commit 2762b6c6 lets the index gate ignore issue numbers linked only from proof folders (here qubes-issues#2248).
