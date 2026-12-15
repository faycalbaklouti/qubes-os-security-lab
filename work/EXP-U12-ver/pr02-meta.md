Repo: QubesOS/qubes-app-linux-pdf-converter, base main (7ea66b6b668d, version 2.2.2), branch from fix02-main.patch (single commit with its test).
Title: client: don't write the output through a symlink [bug:low]
Priority reasoning: replaces one user file chosen by an untrusted archive with a converted PDF (no content control, no code execution); needs the user to unpack an archive and convert in place. Integrity nuisance -> bug:low (a judge could argue sec:low; no exec/confidentiality shown).
Overlap: our open PR #67 in the same repo (_archive, EXDEV) touches a different hunk; `git apply` of both on main is clean (different functions, test added at file end vs before TC_ExpandDir). Pacing: maintainer (marmarek) merged #65 on 10 Dec and has not reviewed #67 yet; consider holding until #67 gets a reaction (ben: fewer PRs) - judge decides.
Body: pr02-body.md.
