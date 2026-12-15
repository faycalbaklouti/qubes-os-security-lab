# EXP-U1b-ver-qvm-template-regular-files-pr: done (JQ12-U1b)

Posted: https://github.com/QubesOS/qubes-core-admin-client/pull/546
Title: `qvm-template: accept only regular files from template packages [sec:low]`
Commit: 1657a8a416281ac38c38d1b0cb4538c6babc99b5, signed with C639016166787AC6, author/committer
`133955468+faycalbaklouti@users.noreply.github.com` (same as #540). Tree 39ab247f = tree of the tested 2d45db8.
Checks: policy/qubesos/code-signing success; readthedocs success; maintainer-tag pending (normal);
continuous-integration/pullrequest failure = only `devel:prep:sources` failed, runner DNS error pulling the image
(`lookup cdn.registry.gitlab-static.net: no such host`, job 18913811909), unrelated to the change. Rendered page:
2 folds, table, 3 code blocks, disclosure last; mergeable.

## Freshness / overlap
- upstream main still 9bd168a; last qvm_template.py change 8ccf850 (in base).
- No duplicate in open/closed PRs or qubes-issues (searches: qvm-template symlink, extract_rpm symlink, ...).
- Open PRs touching qvm_template.py: #540 (ours) merges cleanly; #409, #427, #428, #523 already conflict with main
  and get no additional conflicting file from this branch. If #409 (templates lib refactor) lands, the check moves
  with extract_rpm().
- Cherry-picks cleanly onto release4.3 (4.3.36 reproduced live, so 4.3 is affected).

## Maintainer-view review (kept 2d45db8 code unchanged)
- Tested GNU tar 1.35 with the exact extract_rpm() flags (JQ12-U1b/tartest.py): absolute or `..` symlinks are
  placeholders until the end, so writes through them fail with ENOTDIR; hardlink targets get `/` and `..` stripped and
  stay inside -C; char devices fail as non-root (tar rc=2, extract_rpm already returns False); FIFOs are created with
  rc=0, so the new lstat walk is what refuses them. Nothing is written outside the target during extraction, so a
  post-extraction check is enough; a pre-listing would need a second rpm2archive pass over a multi-GB payload.
- os.walk does not follow symlinks and lists dir symlinks in dirnames, so lstat catches them. Hardlinks inside the
  tree are S_ISREG and harmless (both ends inside the fresh TemporaryDirectory).
- Unit re-run by this judge (JQ12-U1b/unit.log): 144 tests, only test_010_import_appmenus fails (also on main in this
  container); mutant without the check fails the new test (True != False); a FIFO variant of the test passes.

## Priority: [sec:low]
qvm-template deliberately installs templates without running package scripts, so a template package reading or
truncating dom0 user files breaks that design (demonstrated live). Attacker must still get the user to install it
(signed by an enabled template repo key, or --nogpgcheck); a compromised UpdateVM alone cannot. Not mid.

## Body changes vs planned
4 folds -> 2 (live before+after; regression+unit), all verbatim; decisive verbatim lines visible under the table;
added the design sentence (no scripts, so dom0 files should be out of reach), the UpdateVM sentence, why a
post-extraction check suffices (tar behaviour, FIFOs), a PYTHONPATH-not-installed-RPM scope line, release4.3
cherry-pick and #540 merge notes; labelled 2d45db8 in the unit fold as this commit before signing. Test qube names
(u1bver-*) left verbatim to match the published logs. No qubes-issues ticket (PR carries the explanation).
Local shallow clone deleted after the push.
