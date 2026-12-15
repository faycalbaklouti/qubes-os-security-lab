# RESUBMIT-CODE-anaconda-42: held

- Reason (proof_step.py): publish_and_push.py failed: ror(retcode, process.args, | subprocess.CalledProcessError: Command '['python3', '-B', '/srv/qubes-lab/tracker/verification/maintainer-triage/secret_scan.py']' returned non-zero exit status 1. |  | rc 1 |  | push failed; uncommitted proof staging rolled back (or tell the orchestrator if a local commit exists)

- Released 2026-12-15 14:5xZ by the orchestrator: the scan hit was systemd.machine_id values in three guest logs; publish_proof.py now replaces them with <machine-id>.
