# Plan council responses

1. Accepted the destination, file mapping, and index decision. The plan
   now names both README paths and all four local log copies. The brief
   does not request a proof-index change.
2. Accepted the need to separate the provenance of version and build
   details from the copied results. Both pages describe what was run at
   a high level and link the pinned historical record for the serial
   logs. The pages do not add direct links to fault-triggering helpers
   or provide run instructions.
3. Accepted the coverage limits. The vchan recovery result is survival
   and clean exit; payload integrity comes from the separate transfer.
   The HypFS page identifies the absent stock debug arm and that only
   the patched builds ran the normal-use checks. The pages name nested
   x86-64 KVM. The stock proxy's abort and logged count establish the
   observed result, but the count alone does not identify which specific
   bytes the receiver got. The page does not attribute the contents of
   that stream to the buffer-count bug. It makes no claim about other
   hunks in a different Xen 4.19 patch.
4. Accepted the scope and verification changes. The plan now requires
   the style and Markdown checks, the privacy check, and a per-step
   record and closing disclosure. The prose keeps the KSM details and
   says the runs did not measure timing or memory use.

The revised plan removes both semicolons, uses complete sentences,
names the writer's role directly, and describes the tested change in
words without proposing patches. The proof pages link the relevant Xen
policy and state the trigger privilege and observed effect. Qubes policy
links are out of scope for these upstream Xen functional test records.
Folded quotes omit test headers; the untouched local copies retain them.
