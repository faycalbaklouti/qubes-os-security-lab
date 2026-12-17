# Text plan: PR body for the package version check (QubesOS/openqa-tests-qubesos)

Reader: marmarek, who asked for this job on 17 Dec in the status room and owns the job templates. He knows openQA, sut_packages.txt and the reporting script; he needs what the job does, what it compares, how to schedule it, and proof it works on real lists.

Options:
1. Two short visible paragraphs (what and why; how the job runs and the one design exception), then the bold Testing and verification fold (where it ran, a 3-row result table, history replay, synthetic controls, schedule regression, backend note, untested scope, proof link), then two plain trace folds (failing and passing run, decisive lines only), then the disclosure.
2. One visible sentence plus everything else folded. Shorter, but leaves out how to schedule the job (START_AFTER_TEST) and why kernel and xen-libs are skipped, which a maintainer needs before merging.
3. Repository-norm body of one or two sentences (median 11 words). Too short for a new job type the maintainer has to configure in the web UI.
Preferred: 1. The repository's long reference is about 124 words (p90); the visible part stays near that, the rest is folded (D2.6, marmarek 15 Dec: testing info only in the bold spoiler).

Visible facts (V): the job and what fails it; the reporting script only warns while the job passes; the core-admin-client example since the 19 Nov build; the job reads the parent's sut_packages.txt, runs after system_tests_update, and a failure doesn't cancel other tests; the kernel and xen-libs exception and why.
Fold (T): private openQA versions, the replay parent, result table on job 209510 and 204519 lists for branch, main and revert; 35-job replay numbers; synthetic controls; 73 test suites unchanged; qemu vs null module status; untested: openqa.qubes-os.org itself.
Traces (F): job 65/70 failing lines, job 67/71 passing lines.
Proof page (P): all logs, inputs, harnesses, history table.
Dropped (X): the run 1-3 setup problems of the private instance (on the proof page only), the round history.

Title: the commit subject plus the tag from the priority judgement: "Add a job checking component versions across qubes [feat:mid]" (proposed; maintainer-requested test infrastructure, catches a release problem that broke the restore tests and went unnoticed for four weekly runs; not user-facing, so not high).
