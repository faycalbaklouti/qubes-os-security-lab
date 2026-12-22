# Prose council responses: reply

The cut pass did not ask for edits. The reader restated the results
and the decision Ben is being asked to make.

- The proof link is a queue placeholder. The judge fills it with a
  commit permalink before judging or posting. The reviewed proof
  includes revisions, RPMs, distributions and separate detach profiles.
- The reply now says Rdevel and gives the overlap count. The proof
  records the exact builds and ranges. Bare-metal testing would be a
  new experiment, not evidence from these nested runs.
- The fixed-offset result is not a worst-case bound. Method 2b in the
  proof tests back-to-back calls through the operations and shows
  a lower median peak on the PR build too.
- The reader could not say what the code changes. Both texts now
  explain the one attachment map per block listing and the PCI
  listing caches. A full cache-invalidation review belongs on the PR.
  The reply retains the untested USB/GUI scope that matters to #9902.
- The reader marked the workload mix, the loop method, the booted-HVM
  comparison and the client-stack result as skimmable. Each answers
  part of Ben's questions. The disclosure is required.
- The writer also clarified that the ten firmware-only qubes were
  the ones measured at 14-15% each. The 22-qube run was earlier.
  The final round reviews that wording.

## Proof page

- Removed the aside about the PCI-attach-only check. It is not one
  of the measured paths. Replaced the round labels with what they
  mean. Kept the exact facts-file attribution and the council label
  so the proof meets the requested model record.
- Named the `cold` field that contains first-listing samples and
  distinguished the scaling run from the separate concurrency
  baseline. The baseline difference is between separate runs, not a
  code-path contradiction. The instrumented profile runs are
  separate from the latency samples and do not explain every outlier.
- Clarified that the 50 devices were visible through the block
  interface, not `qvm-usb`. The proof reports saved-output parity and
  completion of the tested block operations. A GUI check, bare-metal
  timings, small device inventories and R4.3 are outside the run.
- Retained the earlier setup and reconstructed timeline, the
  per-arm results, RPM and raw-data links, and redaction explanation.
  They are needed to check the claims or use the replay scripts.
