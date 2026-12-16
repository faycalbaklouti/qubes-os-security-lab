# Plan: rework of robur-coop/qubes-miragevpn#25 (code and text)

## Problem

qubes-miragevpn reassembles IPv4 fragments that arrive from the OpenVPN tunnel (`Fragments.process` in `ingest_public`), then throws the result away and gives the raw fragment to `Nat.of_ipv4`. Replies that the server side fragments (UDP above the tunnel MTU) never reach the client qubes. Our PR #25 fixes this; its code was written by a Gemini model, its commit message cites an internal harness, and its body predates the 15 Dec rules (testing as bare text, full traces visible in folds, bare `Written with AI assistance.`).

## Code options

A. Keep the PR's two-line change, written again in this lane: bind the `Fragments.process` result into `Nat.of_ipv4`, exactly as the client side does at `unikernel.ml` lines 132-133. Diff `unikernel.ml` 2+/2-.
B. Extract a helper `reassemble_and_nat cache now hdr payload` used by both the client and the tunnel path. Removes the twin idiom but adds a helper and touches the correct client path; the two callers differ (a `ref` and a fold accumulator).
C. Restructure `ingest_public` to keep fragments in `t` like the client path. Larger, changes nothing the bug needs.

Preference: A. The maintainers' own fixes in this repository are small and local (5cd8457 "add an exception catcher in the transmitter as well" copies an existing pattern into the sibling path; 464d177 adds one explicit error). C3.2 (no helper with one new caller) and C3.3 (nothing beyond the bug) point the same way.

## Commit layout options

1. Fix commit, then a separate `update hashsum` commit (the PR's current layout). Every maintainer PR in the log does this (fe5e6d2, d14c70c, 57eadae, 8ccc79a, all by palainp, merged by hannesm).
2. One commit with the code and the hash. Each commit would pass CI alone, but it departs from the repository's convention.

Preference: 1. There are no unit tests in the repository (CI is the reproducible build plus a hash comparison), so there is no test commit to split out.

Fix commit message: lowercase imperative subject in the log's style ("use the reassembled packet from the tunnel for NAT"), a three-sentence body with cause and effect, `Fixes #24`. The internal "shim harness" note goes.

## Text options

a. Short body like the maintainers' PRs (their PR bodies are mostly empty or one line): what breaks, the cause, the fix in two or three sentences; the hash commit in one sentence; bold Testing and verification fold with three to five sentences and the proof link; one plain fold per run with the decisive lines only (the two `5_udp_*_fragmented_reply` lines and the ping line, base and head); `Fixes #24`; the one-sentence AI disclosure.
b. Visible text only, no folds, everything on the proof page. Shorter, but loses the decisive before/after lines that let a reviewer judge without clicking.
c. Keep the current body and only replace the disclosure. Fails the 15 Dec rules (testing as bare visible text, full traces).

Preference: a. It meets the user's 15 Dec rule ("Decisive lines only"), and marmarek's steer that testing goes into its own bold fold; the visible part stays as short as the repository's own PRs allow while still saying what breaks.

Title: keep `ingest_public: forward reassembled IPv4 packet to NAT [bug:mid]`, or align it with the new commit subject (`use the reassembled packet from the tunnel for NAT [bug:mid]`). Preference: align with the commit subject (D2.1: a PR title is the commit subject plus the tag).

## Proof

The tree is identical to the tested head's tree if the hash line stays `d984370d...`; the bare-metal run at tracker 64c342320 then still describes the shipped binary. One reproducible rebuild of the final tree confirms the hash CI compares today. No new lab run unless the hash differs.

## Kind

`[bug:mid]` kept: functional loss of fragmented UDP replies for client qubes behind this VPN qube, no security claim.

## Decision after round 1 (GPT 6.3 Astra)

- Code: option A. The client path already uses the same `Option.bind ... Nat.of_ipv4` (C2.1), and it is the smallest change (C3.1); B would add a helper with two callers that keep their caches differently (a `ref` in `add_vif`, the fold accumulator that `ovpn_loop` saves into `t.oc_fragments`), C changes nothing the bug needs.
- Commits: layout 2, one commit with the code and the hash, so every commit passes CI's hash comparison on its own (user rule of 15 Dec). The repository's own precedent is layout 1; the subject keeps its lowercase imperative style (5cd8457, 464d177).
- Text: option a, without a visible hash sentence; the hash goes into the Testing and verification fold. Plain folds name what was run (probe script, build and hash comparison). Title: the commit subject plus `[bug:mid]`. Folds, suffix and disclosure are our submission rules, not a robur preference.
- Proof: tree equality checked directly (`24db84bb` for the tested f9fcab55 and the final commit); an addendum proof page records it, links the original logs and carries the per-step model table.
