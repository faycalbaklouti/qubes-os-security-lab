# Follow-up and proof plans for QubesOS/qubes-issues#9849

Ben asked for links to every PR named in the earlier run. He also asked what happens with the two new PRs, including when policy denies the bulk service. The new measurements distinguish the unmodified updater from a benchmark-only call added to its Next path.

## Reply

- Lead with the linked six-PR inventory and confirm that the two new PRs weren't in that run. Link each explicit PR mention. Define the two groups by their links in the lead, then use linked references to those definitions in the timing table so it doesn't repeat eight URLs per row.
- Alternative: lead with 396 ms and link the benchmark as evidence. Shorter, but it would make a harness-only result look like a gain from the PRs as submitted and would bury the policy-denied case.
- Prefer the first option. [Ben's follow-up](https://github.com/QubesOS/qubes-issues/issues/9849#issuecomment-7957866812) explicitly asks for links, a comparison without the new pair, and the denied case. Identify the same-boot nested R4.4 runs, 306 qubes and KSM off. Group the warm results by the PRs installed; keep cold timings and secondary variants on the permalinked proof page. Report both warm runs with the updater unchanged, not a mixed cold/warm median.
- Note that the unchanged updater never calls the bulk API. The benchmark-only call still leaves 303 state lookups without the earlier client PR. The combined stack needed two conflicts resolved, with the details on the proof page. Even the fastest wired median stays near 396 ms because bulk still fetches properties for all 306 qubes.
- Say that the fallback rows inject errors in dom0, that a separate policy check denied a non-dom0 request, and that interface-qube latency was not measured. End with the 100 ms comparison and the requested model disclosure.

## Proof page

- Put a short result first. Include a linked eight-PR table with head commit SHAs, release and KSM state, timing and RPC tables, policy and normal-use checks, linked logs and a per-step model table.
- Alternative: mirror the benchmark report in full. It would expose setup identifiers and make the result harder to find. Keep the evidence in linked, scrubbed logs instead.
- Prefer the first option. Ben asked for performance with and without the new pair and for denied-service fallback. Separate the first post-restart run from the two warm unchanged-updater runs. Name the 306-qube setup and halted-qube `netvm` choice, include the daemon profile, and explain why startup prefetch did nothing. Use descriptive labels alongside the arm keys needed to find logs. Separate real policy evaluation from error injection in dom0. Record how the combined stack resolved conflicts. Don't claim interface-qube latency, a real update, or bare-metal measurements.
- Identify KSM off on both host and dom0, disabled QEMU memory merging, and the event-loop workaround. Show run counts and ranges in each warm timing table and account for the extra recorded variants. Cross-link the first proof and Ben's follow-up and leave the quoted comment alone.
- Link explicit PR references throughout both drafts. Use the proof permalink placeholder in the reply. Keep model names in the dedicated per-step table and closing disclosure, verified against transcripts. Run the issue-kind style check on the proof and the comment-kind style check on the reply.
