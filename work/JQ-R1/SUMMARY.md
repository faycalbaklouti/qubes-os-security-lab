# JQ-R1: judge for R1-254-keyring-revision (QubesOS/qubes-core-admin-linux#254)

Lane dir: aws:/srv/qubes-lab/runs/completion-20261212/JQ-R1/. Worked 2026-12-14 04:01-04:25 UTC on claude-opus-5-5
(no refusals, no subagents, no other model).

| Item | Decision | Record |
|---|---|---|
| R1-254-keyring-revision | held (gate 2, maintainer-view review) | JUDGE-QUEUE/held/R1-254-keyring-revision.md (copy in this dir) |

The revision answers marmarek's keyring request on #254, and its receive side is sound. Its key export ignores the
caller's `--releasever`, `--repo=` and `--setopt=<repo>.enabled=1`, while the UpdateVM's dnf honours them. The
`--releasever` case is the STAGE 2 call of `qubes-dist-upgrade` (`--action=update --releasever=<next> qubes-release`):
the keyring would hold only the running release's key, so the next release's packages would be refused and an in-place
upgrade would stop. R1's tests didn't cover it. A rework lane has to fix it before anything is pushed; the held record
lists the exact checks, the live A/B to run, the priority call (`[sec:mid]`) and a title for the next judge.

Gates that passed: the thread (re-read live: head `fd8c3383`, only codecov and marmarek's 12 Dec request, no reviews),
the issue (#11404 ours, open, unassigned, no other PR), and the Matrix inbox (no message from an
`:invisiblethingslab.com` account after 2026-12-13 00:25 UTC; the only ones are ben's two on 12 Dec).

Evidence (container checks on the build host qubes-lab-aws2, boot_id 03c1f25f-f96a-42fc-a8fb-568056a3ad7b):
- `evidence/judge-checks-releasever.log`: the revision's own argument loop and `export_repo_keys()` for the
  dist-upgrade-style call give `KEY-qubes-4.3-primary` while the UpdateVM's dnf resolves the 4.4 key; passing
  `--releasever` to the export gives the 4.4 key.
- `evidence/judge-checks-repo-opts.log`: `--repo=qubes-dom0-unstable` and `--setopt=qubes-dom0-unstable.enabled=1`
  leave the unstable key out; `--enablerepo` (control) includes it.
- `evidence/judge-checks-dbpath.log`: `rpmkeys -K --dbpath DIR` trusts only DIR's keys on rpm 4.20.1 and rpm 6.0.2.

Public actions: none (no push, no title, body or comment edit, no reply, nothing on Matrix), so nothing was logged in
ACTIONS.md. Local scratch (/tmp/opencode/JQ-R1, with the shallow clone) was deleted after the records were copied here.
