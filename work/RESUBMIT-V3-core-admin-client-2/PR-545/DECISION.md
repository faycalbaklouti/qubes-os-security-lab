# PR 545: decision

Rewrite, queued as pr-revision with a new title and body.

- The posted PR combined five changes (scrypt bound with a new option, a 32 MiB qubes.xml read, a missing-volume check, verify-only handlers, failed-archive tracking) in 6 files without repository tests. Narrowed to the last one, QubesOS/qubes-issues#11402 (the issue's tag [bug:low], which the title now carries instead of [bug:mid]).
- Owner: ExtractWorker3. Its exit code is the only failure signal _restore_vm_data() reads, and restore_do() (marmarek's #520) already turns it into "Error extracting data". The flag is set in cleanup_tar2(), where the failure is already decided and logged (tar non-zero, forced termination, failed import process), and run() exits 1 after the remaining archives.
- Tests: two in TC_00_BackupRestore running the real worker. A third test of the forced-termination condition was removed in the shape round (it checked the flag, not the exit status).
- Diff against the base: posted 6 files changed, 117 insertions(+), 12 deletions(-); revision 2 files changed, 70 insertions(+), 2 deletions(-) (10 code lines in one file).
- The other four changes are not resubmitted (non-security work is stopped); tracker note PR-545/TRACKER-NOTE.md. QubesOS/qubes-issues#11383 and #11401 name #545 as their fix in their bodies; the orchestrator should correct those lines when this revision is pushed.
- New live run: 4.3.36 + #520 and the same + this fix built as RPMs on a Qubes OS 4.3.2 dom0; restores of three truncated backups and of intact ones.
- Final tree 00e97786f274ffc44ec1f58fa4b49ca8b2bc3360, shape round 2.

Earlier rework lanes (RESUBMIT-CODE-core-admin-client-w2a for 543/544, -w2b for 545/547/548) ran on another aws2 host whose transcripts are not readable here, so none of their code is reused: every changed line was written in this lane (Claude Opus 5.5, lane RESUBMIT-V3-core-admin-client-2, transcript /srv/lanes/RESUBMIT-V3-core-admin-client-2/out.jsonl). Code kept from the posted PR head was written by Claude Opus 5.5 (RESUBMIT-ATTRIB/attribution.json). Maintainer comments: none that ask for anything (only marmarek's "PipelineRetry" on #544, a CI retrigger), so no reply is queued.
