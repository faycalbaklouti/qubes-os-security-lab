# RESUBMIT-V3-manager lane notes

writer model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5; writer gate: Fable 5.2 unavailable at start, family.note 2026-12-16T03:50:05Z)

skills loaded: qubes-code-quality debe010d, qubes-description-quality 05feccfa, clear-human-communication bb48f5b4, qubes-submission-council cbac893b, qubes-maintainer-review 988273c9 2026-12-16T03:52:20Z
guide read: qubes-manager (qubes-code-quality/references/repos/qubes-manager.md, families/desktop-ui.md) 2026-12-16T03:52:20Z

2026-12-16T04:00:32Z model route: anthropic/claude-opus-5-5 failed; the retry engine moved this session to ai-gateway-anthropic/claude-opus-5-5 (same model, other route). Every step after this time ran on that route until noted.

## Code provenance and new branches (2026-12-16T04:14:49Z)

- #485 v3/485: fix ebe46a28 + tests c59d76b0, every changed line written again in this session; tree 8c730e3f8af4bee4dfa0c0834a099cf25fc90270 = PR head tree (proof cc1506df still applies).
- #486 v3/486: fix 4625eb2 + tests bf4afd2, written again in this session; tree 41c8d2aa8478ff8dd69b3d06f559c151795dce31 = PR head tree (proof 364fee3d applies).
- #488 v3/488: fix 7f3095d (utils/backup/restore/template files and the commit message taken unchanged from 0c8d0eab, written by Claude Fable 5.2 in EXP-U38-FABLE-PATCH: 545 Fable 5.2 assistant messages, no other family) + tests 981181f; tree d9ac6b060d33fa877824d5f762662afb4c1da910 = PR head tree.
- #487 v3/487: fix cff0537 + tests 11e5e16, code from 54f38f00 (Claude Opus 5.5, EXP-U14-VER-R2: 177 Opus 5.5 assistant messages, no other family) with the code comment and two test comments rewritten; tree 558af08178009df6ab6bc78b5044353e039092b6. samecode.py (Python 3.13.9, CI image): settings.py and test_vm_settings.py compile to the same code objects as the PR head (line numbers and docstrings ignored); settings.py differs from main (control).
- #484: rewrite in progress (the PR's code: original commit by Gemini 4 Carbon; the 10 Dec revision and the RESUBMIT-CODE-manager draft have no transcript on aws2).

## Final state (2026-12-16T05:20:06Z)

- Queue items written: RESUBMIT-V3-manager-PR-484 (pr-revision, reply), -485 (pr-revision), -486 (pr-revision), -488 (pr-keep, closed by marmarta 2026-12-15T16:12:45Z).
- #487 held after shape round 3 (PR-487/HOLD.md); nothing queued or pushed.
- Final trees: 484 88d84766, 485 8c730e3f, 486 41c8d2aa, 487 a481f96a (held), 488 7373e724; each commit's tree equals the tree CI ran on.
- perf2bm: three #484 live runs (exit 1 harness stop, exit 0 previous revision, exit 0 final code); stock packages restored, rpm -V clean, qubes removed each time.
- No compaction in this session, so no skill reload was needed.
