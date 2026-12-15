# RESUBMIT-CODE-builderv2-w2 lane notes

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-maintainer-review, qubes-submission-council 2026-12-15T12:12Z
guide read: qubes-builderv2 (references/repos/qubes-builderv2.md, read at 12fc331) 2026-12-15T12:12Z
host: aws2 boot_id f5499e3c-8777-430a-b19c-e05bdad32330; model: claude-fable-5-2 per lane config (to verify in out.jsonl)
## Resume run 2 (session on claude-opus-5-5, writer gate: Fable 5.2 constrained)
skills loaded: qubes-code-quality 89ff5616, qubes-description-quality f4e23140, clear-human-communication ce0062ea, qubes-maintainer-review cac13d2e, qubes-submission-council c4bf7894, qubes-code-quality 61b35fae 2026-12-15T13:30Z
guide read: qubes-builderv2 (references/repos/qubes-builderv2.md, read at 12fc331) 2026-12-15T13:30Z
root-cause study read: DUP-999-ROOTCAUSE/INSTRUCTIONS.md 2026-12-15T13:30Z
host: aws2 boot_id f5499e3c-8777-430a-b19c-e05bdad32330; model of this session: claude-opus-5-5 (PI_MODEL)

## Resume run 2: checks and decisions (2026-12-15T15:23Z)
- Duplicate check: docs/submissions.md lists #272, #273 and the issues #11390, #11391 as ours; nothing else of ours covers them. GitHub search (anonymous, 15 Dec): PRs mentioning update-rpmbuildinfo or buildinfo in QubesOS/qubes-builderv2:
  total 2 
  https://github.com/QubesOS/qubes-builderv2/pull/272 open faycalbaklouti sign_rpm: validate filenames in update-rpmbuildinfo [bug:low]
  https://github.com/QubesOS/qubes-builderv2/pull/154 closed egbedo Improve Build Reproducibility for Core Admin Client 
  total 2 
  https://github.com/QubesOS/qubes-builderv2/pull/272 open faycalbaklouti sign_rpm: validate filenames in update-rpmbuildinfo [bug:low]
  https://github.com/QubesOS/qubes-builderv2/pull/154 closed egbedo Improve Build Reproducibility for Core Admin Client
- #273 is covered by fepitre's open #275 ("Supersedes #273"), so it is withdrawn, not reworked.
- Non-security stop (agreements e63a32b568): #272 is a revision of an already open non-security PR, done because the task applies the 14 Dec rules to existing submissions; the queue item says so and leaves the go/no-go to the judge, with the reason the current head must not stay (it fails the sign stage for dummy-psu). #273 is a withdrawal, not a submission. The separate truncation bug is a tracker note (PR-272/TRACKER-NOTES.md).
- Host note: this session runs on the machine the aws4 alias reaches; aws3 and aws4 reported CAPACITY WAIT (private_labs 5/5); the e2e ran on e2e1 (CAPACITY OK, private_labs 0/1), in a podman container, no VM.
- Owner note and duplication counts: PR-272/DECISION.md. Guide read before the first edit (13:30Z); first edit 14:30Z.
