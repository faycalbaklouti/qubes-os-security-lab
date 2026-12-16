# PR 543: decision

Rewrite (small), queued as pr-revision.

- Owner: RestoreInDisposableVM.finalize_tags() in dom0, which runs after the restore disposable exits. The posted commit discarded the two restore-only tags on every restored qube, adding two admin.vm.tag.Remove calls per qube on every restore. The council (GPT 6.3 Astra, plan round 1) pointed out that finalize_tags() already reads the tag list; the revision reuses that list and removes only tags that are present, so an ordinary restore makes the same Admin API calls as on main and the fix commit passes the unchanged test_060. That also allows the test change to be its own commit.
- Tests: test_060_finalize_tags extended (restored1 carries both tags and both are removed; restored2 has neither and gets no removal). Three arms: fail on main, pass, fail with the fix reverted.
- Kind: [sec:low] from the cross-family kind review SEC-KIND-XFAM ("confirmed [sec:low]"); title changes from [bug:mid]. Security grounds first in the body.
- Base: main e0746d6 (the posted base 9bd168a fails CI pylint, fixed on main by 38dc70d).
- Diff against the base: posted 2 files changed, 15 insertions(+), 1 deletion(-); revision 2 files changed, 12 insertions(+), 2 deletions(-) (fix 4 code lines plus docstring, test 6 lines).
- Final tree 36c8d59d6852214ecad7e39ea513dfbcc4f01a2f, shape round "ship".
- New live run (the code changed): 4.3.36 + this fix built as RPMs on a Qubes OS 4.3.2 dom0, paranoid restore of a backup with one tagged and one untagged qube.

Earlier rework lanes (RESUBMIT-CODE-core-admin-client-w2a for 543/544, -w2b for 545/547/548) ran on another aws2 host whose transcripts are not readable here, so none of their code is reused: every changed line was written in this lane (Claude Opus 5.5, lane RESUBMIT-V3-core-admin-client-2, transcript /srv/lanes/RESUBMIT-V3-core-admin-client-2/out.jsonl). Code kept from the posted PR head was written by Claude Opus 5.5 (RESUBMIT-ATTRIB/attribution.json). Maintainer comments: none that ask for anything (only marmarek's "PipelineRetry" on #544, a CI retrigger), so no reply is queued.
