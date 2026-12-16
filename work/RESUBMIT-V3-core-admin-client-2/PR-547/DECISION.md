# PR 547: decision

Keep the code, new commit layout; queued as pr-revision.

- Owner: QubesVM.klass, the only place parsing admin.vm.List for one qube's class. Code byte-identical to the posted commit c12b4e7f.
- Commits: the fix (message reworded, tool co-author trailer dropped), then test_021_klass_dom0 (fixture reordered so dom0 is the second line; taking the first line now fails).
- Diff against the base: posted 2 files changed, 15 insertions(+), 4 deletions(-); revision 2 files changed, 15 insertions(+), 4 deletions(-).
- Final tree 3df6793cc90d36c313ef67f2d8a07b9a035f53af, shape round "ship".
- No new live run: shipped code unchanged; the 12-13 Dec run of the identical 4.3.36 backport stays.

Earlier rework lanes (RESUBMIT-CODE-core-admin-client-w2a for 543/544, -w2b for 545/547/548) ran on another aws2 host whose transcripts are not readable here, so none of their code is reused: every changed line was written in this lane (Claude Opus 5.5, lane RESUBMIT-V3-core-admin-client-2, transcript /srv/lanes/RESUBMIT-V3-core-admin-client-2/out.jsonl). Code kept from the posted PR head was written by Claude Opus 5.5 (RESUBMIT-ATTRIB/attribution.json). Maintainer comments: none that ask for anything (only marmarek's "PipelineRetry" on #544, a CI retrigger), so no reply is queued.
