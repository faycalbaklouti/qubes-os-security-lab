# QubesOS/qubes-vmm-xen#224: judgement on the planned body

Verdict: **change first**

The first two lines are clear: the crash, when it happens, and why. The new dom0 paragraph is good evidence, but the planned body has four problems:

- It contradicts itself. The Verification list still says "Not reproduced directly in `dom0`", while the new paragraph says it was.
- The decisive result (139 139 139 with stock, 125 125 125 with the patch) is only inside folds.
- The bare-metal fold confuses more than it proves. Its "PR xen-libs" half actually ran the stock library again (rpm refused the install), and its "normal qvm-run afterwards" line is empty. A maintainer who opens it gets new questions. The paragraph's "also reproduced on bare metal" plus the README link is enough.
- The CI fold repeats "CI: all jobs pass". It only shows three status lines, and the `pending` maintainer-tag line invites a question for no gain.

The untested scope stays in: the second-1-MiB-call scenario wasn't run in dom0, and guests aren't changed by this patch.

## Edits to the planned body

1.
replace: `- Not reproduced directly in `dom0` (where `qrexec-client` uses this library).`
with: `- `dom0` (where `qrexec-client` uses this library), Xen 4.19.6 `xen-libs` with this patch: see "End-to-end test in dom0" below. There the failure was forced for one process; the second-1 MiB-call scenario itself was not run in `dom0`.`

2.
replace: `Tested end to end on Qubes OS 4.3.2 (nested lab, dom0 Xen 4.19.6):`
with: `### End-to-end test in dom0\n\nTested end to end on Qubes OS 4.3.2 (nested lab, dom0 Xen 4.19.6):`

3.
replace: `so only that process loses grant sharing. With stock`
with: `so only that process loses grant sharing.\n\nWith stock`

4. add visible lines after `proofs/QubesOS__qubes-vmm-xen__224/README.md` (end of that paragraph, before the blank lines and "Full traces of the end-to-end runs"):

````
```text
-- stock xen-libs: xen-libs-4.19.6-7.fc41.x86_64 libxenvchan eb8a9241544ec895
   failing grant sharing, env 'MALLOC_PERTURB_=165', 3 runs, exit codes: 139 139 139  (125 = clean failure, 139 = SIGSEGV)
-- PR xen-libs: xen-libs-4.19.6-7.fc41.l3pr224.x86_64 libxenvchan 94d89e08e644754d
   failing grant sharing, env 'MALLOC_PERTURB_=165', 3 runs, exit codes: 125 125 125  (125 = clean failure, 139 = SIGSEGV)
```
````

5. remove fold: `Bare-metal attempt (stock part only; the PR library was not installed there)`

6. remove fold: `Unit tests / CI on the PR head (GitHub checks)`

Keep the Before and After folds as they are. The After fold honestly shows the one vchan timeout that the paragraph mentions. `Written with AI assistance.` stays as the last line.
