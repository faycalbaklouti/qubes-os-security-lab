# PLAN (hold fix, 21 Dec): XEN-QI-4-issue

Problem: the pre-judge held the issue body because it claims a live crash on upstream Xen but shows no observed trace (D3.7: an issue that claims a live result carries one fold with the observed trace), and because its proof link points at a bare trace file with no per-step model list. The orchestrator granted the fix the judge proposed, with one council round on the changed body.

Reader: Qubes OS maintainers deciding the severity. They should see the claim in the visible text and be able to check the crash in one glance without leaving the issue.

## What changes, and nothing else

1. Steps to reproduce: the proof link moves from the trace file to the proof page (tracker commit 732556ff, `proofs/xenproject__xen__pt-irq-device-intx-bounds/README.md`), which lists the model of each step and links trace 48 and the reference patch. The label changes from "Trace:" to "Proof:" because the link is now a page, not a log.
2. Additional information: one collapsed fold, summary `Observed trace (decisive lines; full log on the proof page)`, after "No workaround known." and before the disclosure sentence. It quotes six lines of trace 48 byte for byte, in file order, in two code blocks: the unpatched run (the bind returning 0 for device 127, the RIP in `hvm_dpci_eoi+0x263`, `rax` with bit 63 cleared, Xen's `FATAL TRAP: vec 13, #GP[0000]`) and the run with the reference patch (the bind returning -22, the guest surviving both EOIs). One plain label line above each block says which run it is.
3. Nothing else in the body changes. The disclosure sentence stays as it is if the round-4 critic is again GPT 6.3 Astra; otherwise it names the critic that reviewed this change.

## Options

A. One fold with both runs, two labelled code blocks (chosen). The skill asks for "the one fold with the observed trace" in an issue, and the patched lines show the reference patch's claim in Additional information.
B. Two folds, one per run, as in a PR. That is PR shape (D2.6); an issue gets one fold (D3.7), and a second summary line adds clutter for the reader.
C. Only the unpatched lines. The patched result is already claimed in the visible text ("the bind returns -EINVAL and Xen keeps running"), so leaving its two lines out would leave a claim without its observation.

Submission rules that decide it (no maintainer asked for this exact layout): issues carry one fold with the observed trace in Additional information (qubes-description-quality D3.7); decisive lines only, full logs on the proof page (user, 15 Dec: "Decisive lines only"); folds sit before the trailer line (D2.6).

## Left out

Any other trace line (boot log, register dump beyond `rax`, call trace); the harness's own run headers; trace line numbers; anything from the proof page or other sources.

## Choice

Option A (plan critic openai/gpt-6.3-astra agreed; its two blocking points are answered in COUNCIL/XEN-QI-4-issue-body/round-1/RESPONSES.md: whether to file at all is the user's decision of 21 Dec, and the proof page's model list is left to the judge). Council: plan round as item XEN-QI-4-issue-body round 1 (`--kind plan`), then the changed body as XEN-QI-4-issue round 4 (`--kind issue`), the round the orchestrator granted.
