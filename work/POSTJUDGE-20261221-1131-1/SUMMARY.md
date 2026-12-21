# POSTJUDGE-20261221-1131-1 summary

Judged one item. Nothing was posted, mailed or sent to Matrix.

| Item | Decision | Reason | Style check |
|---|---|---|---|
| XEN-QI-8-issue | post | New qubes-issues tracking report `HVM qube with two vCPUs can crash the host through the emulated PIC [bug:mid]` (Bug report template, P: default) for the unpatched upstream Xen vPIC poll race. The bytes match the clean round-3 council (sha256 c99cc40a...), every result is on the kits proof page or its logs at 583df300 or matches xen.git and qubes-vmm-xen at the stated heads, and no duplicate exists. | `--kind issue`: 0 failures, 0 warnings (INFO only: title 67 characters, 330 words, one passive) |

Verdict: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/XEN-QI-8-issue.json`.

## Steps and models (from the transcripts)

| Step | Model |
|---|---|
| Finding, kit review | Gemini 4 Carbon (XK-review-carbon SUMMARY.md) and the finders the kits page names (Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2, Claude Opus 5.5); no transcript on aws2, lanes4 unresolvable |
| 15 Dec re-run on release builds | XEN-KITS-PUBLIC on aws2: Claude Fable 5.2, Fable 5.1, Opus 5.5, with GPT 6.3 Astra |
| Fact sheet, tag, title | priority judge XEN-QI-PRIO-20261221 |
| Issue text | anthropic/claude-opus-5-5 (XEN-QI-W-8, 126 of 126 assistant messages) |
| Council rounds 1-3 | openai/gpt-6.3-astra |
| This judgement | anthropic/claude-opus-5-5 (this lane; the first attempt of this turn was declined by the same model and re-run on it) |

## Follow-ups for the tracker (not blocking)

- The kits proof page's model line leaves out Claude Fable 5.1 and GPT 6.3 Astra, which appear in the XEN-KITS-PUBLIC transcripts.
- The body quotes the two panic lines without the `(XEN) ` prefix and the colon after `Panic on CPU 3`; the words match the page.
- The writer lane's wait loop (`pgrep -f` matching its own shell) made each council wait run to its deadline (XEN-QI-W-8 NOTES.md).
