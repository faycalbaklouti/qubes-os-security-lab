# Standalone Xen proof pages

Concurrent privileged HypFS reads can return the wrong value or fail. The
stock vchan socket proxy aborts in the recorded local `EAGAIN` run.

## Options

1. Keep both results in the old collection and link to the relevant log
   folders. This avoids copying files but leaves readers on a long
   multi-bug page with a date in the path.
2. Add two date-free proof pages with the result first, a short account of
   what the tested fix changes, and a compact before/after table. Copy only
   the matching, already-published scrubbed logs unchanged. Fold the few
   lines that establish the result, and link the complete local log copies.
   Explain why neither bug crosses a privilege boundary. Describe what
   ran, the build and environment, and the limits of each test. Link the
   pinned historical record, which supplies the serial logs and build
   context. Do not add executable test procedures.
3. Embed the full logs in each README. This makes each page self-contained
   as one file but buries the distinction between the relevant output and
   the serial boot records.

Option 2 creates stable, single-topic links and follows the
tracker's plain-English evidence rule and Xen `AGENTS.md` sections 1 and
5.1: state what was verified, and classify scope by trigger privilege and
observed effect. Describe the tested changes without proposing or
attaching upstream patches. This adds no submission, new test, tool code,
or change to the historical collection or proof index.

The historical source is tracker commit
`7aa9765817721365bdbc62be77855b9d8e049244`. Check each log copy against
its source blob. Check closed and opened folds and both themes at desktop
and phone widths. Run both Markdown and issue-style checks, then scan the
candidate for secrets and private identifiers. Include the full recorded
model history and name the original tester, proof writer, and actual
council reviewer in the closing disclosure.

## File mapping and scope

- `proofs/xenproject__xen__hypfs-shared-path-buffer/README.md`: use the
  `stock-debugn-e2e.log`, `patched-debugn-e2e.log` and
  `patched-debugy-e2e.log` from `xen-hypfs-path-buffer-1/` beside the new
  page. The two-thread test has no stock debug arm. Ordinary operations
  ran on both patched builds.
- `proofs/xenproject__xen__vchan-socket-proxy-read-size/README.md`: use
  `e2e-vchan.log` from `xen-vchan-socket-proxy-eagain-1/` beside the new
  page. The recovery arm shows survival and clean exit, not verified
  payload content. The independent normal-use run checks integrity in
  each direction. Describe only the tested staging change, not unrelated
  hunks in a different patch.
- Keep the stock and patched runs tied to nested x86-64 KVM and
  `fd1959f8f6f5`. State where KSM was on and off, and say these were
  correctness tests, not timing or memory measurements.
- Quotes omit harness headers. Full copies keep the already scrubbed
  originals unchanged. The four serial logs stay at their historical
  paths because they include a test-machine name.
- Leave the index alone. The brief asks for two standalone paths and
  a publisher handoff, not a wider change to the proof catalog.

skills loaded: clear-human-communication, qubes-code-quality,
qubes-description-quality, qubes-submission-council, github
(2026-12-22T14:22:02Z). Xen repository guide read. No tracker-specific
code guide exists.
