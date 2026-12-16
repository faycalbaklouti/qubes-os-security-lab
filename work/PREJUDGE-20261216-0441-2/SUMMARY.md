# PREJUDGE-20261216-0441-2

skills loaded: qubes-description-quality, qubes-code-quality, qubes-submission-council, clear-human-communication 2026-12-16T04:45Z
Judge model: anthropic/claude-opus-5-5 (PI_MODEL of this session, no fallback). Final live read of all six PRs through the anonymous API at 04:54Z; snapshot taken_at 2026-12-16T04:07:35Z. Verdicts written 2026-12-16T04:56:02Z.

| Item | Decision | Reason | style-check (body / commit-msg / shape) |
|---|---|---|---|
| RESUBMIT-V3-core-admin-addon-whonix-PR-32 | post | Body-only rework; the body is the clean prose round's cut text; code unchanged (tree a19caf6a); no comments. | 0 F, 1 W (S6 on the disclosure sentence) / 0 W / 0 F, 1 W (same-stmt isinstance LocalVM, explained in DECISION.md) |
| RESUBMIT-V3-core-admin-linux-2-PR-255 | hold | The linked proof page (da82577f) has no per-step model section, and its one-line list names Fable 5.2 as the text writer, while this body is by Fable 5.1 plus Opus edits and GPT cuts. Fix: orchestrator runs models_step.py for this item, then a new pre-judge. | 0 F, 1 W (W12 possessives) / 0 W / 0 F, 1 W (size 32) |
| RESUBMIT-V3-core-agent-linux-704 | hold | The firewall.py fix is line for line candidate c3d9c2da of lane RESUBMIT-CODE-core-agent-linux, whose transcript isn't on aws2 (lanes4 unreachable), so its author can't be verified. Fix: lane RESUBMIT-V3-core-agent-linux writes the change again in its own session. | 0 F, 2 W (S6 x2) / 0 F, 1 W each (firewall: prefix) / 0 F, 3 W (size 38, test-copy, old-tests) |
| RESUBMIT-V3-core-agent-linux-712 | post | One-commit revision (tree a65edfa3) by Fable 5.2 and Opus 5.5; shape ship; body is the round-3 cut text; [sec:high] matches qubes-issues#11350 and builder-archlinux#83. | 0 F, 0 W / 0 W / 0 F, 0 W |
| RESUBMIT-V3-core-agent-linux-715 | post | Same tree as the posted head with the tool trailer dropped; shape ship; body is the round-2 cut text plus two recorded restorations; [sec:mid] per SEC-KIND-XFAM. | 0 F, 4 W (lead names qubes.OpenInVM; W11 x3) / 0 F, 2 W (prefix; --view-only flag) / 0 F, 0 W |
| RESUBMIT-V3-core-agent-windows-PR-19-revision | hold | The body's prose round has no RESPONSES.md. The text itself complies (cut text minus three reader-quoted sentences). Fix: lane RESUBMIT-V3-core-agent-windows writes that file, with no text change, then a new pre-judge. | 0 F, 1 W (T1 framing opener) / 0 W / 0 F, 1 W (size 135) |

## Answers to the warnings (posted items)

- PR-32 S6: the long sentence is the one-sentence disclosure, which the rule fixes in form. same-stmt: the LocalVM guard is needed on the feature-set path that `apply_tags_and_features()` doesn't cover (DECISION.md duplication counts).
- #715 lead: the service name `qubes.OpenInVM` is part of the security grounds, which come first. W11 x3: the sentences explain the `xdg-open`/`exo-open` mechanism, and their identifiers are what a maintainer greps for. Commit-msg: `qubes-open:` is the component prefix, and `--` is the `--view-only` flag.
- #712: no warnings.

## Evidence

- Body sha256 re-checked on the lab host right before the verdicts were written (unchanged). The bundle sha256 of every pr-revision matches its item, and bundle head trees equal tree_hash (d043d638, a65edfa3, ed0ed97a, 3c528710). The pr-keep heads were checked too (a19caf6a, f35a6e23).
- Raw style-check outputs: style-body-<id>.txt and style-commits-shape.txt in this folder.
- Transcripts read on aws2 (lanes4 doesn't resolve): RESUBMIT-V3-core-admin-addon-whonix, -core-admin-linux-2, -core-agent-linux, -core-agent-windows (plus attempt-1), REV-255-FABLE attempts 1-7, RESUBMIT-CODE-core-agent-linux-w2b attempts 1-5. All of them are Claude, except one gemini-4-neon message in REV-255-FABLE attempt-1 (read lab status only) and nine GPT 6.3 Astra messages in attempt-3 (wrote a stop marker only). There is no transcript for RESUBMIT-CODE-core-agent-linux (lane host <lab-host>).
- PR-19 provenance: of the new commit's 45 distinct added lines, 41 are in the S7 patch (Claude Opus 5.5) and 4 are new. None is among the Gemini review lines in prov19/.

## Model record

| Step | Model |
|---|---|
| All checks, the live read, the verdicts and this summary | anthropic/claude-opus-5-5 (this session; no refusal fallback answered) |

No council round was re-run. Nothing was posted, pushed or claimed, and no subagents were started.
