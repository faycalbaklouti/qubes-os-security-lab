# RESUBMIT-PROSE-core-qrexec: summary

| PR | written or skipped | council result | model line |
|---|---|---|---|
| [QubesOS/qubes-core-qrexec#263](https://github.com/QubesOS/qubes-core-qrexec/pull/263) | written: `PR-263/body.md` (sha256 `1d1944721c7550b26b8aaf1b0bd5c5c7d9b37b7c96b221352c75fe60241f9cdd`, 50,851 characters, 457 visible words); title unchanged, so no title.txt | clean in round 5 of 5, the arbiter round (3 valid critiques, 0 blocking points) | `Models used: finding of the redirect case by Gemini 4 Carbon, verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.` |

## What the judge applies

- Item `JUDGE-QUEUE/items/RESUBMIT-CODE-core-qrexec-263.json` (kind `pr-revision`, unchanged, because the code lane rewrote the commit). This lane added three keys and changed nothing else:
  - `body_file`: `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-PROSE-core-qrexec/PR-263/body.md`
  - `body_council`: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-PROSE-core-qrexec-263`
  - `model_line_sources`: the record behind each step of the model line (copy in `PR-263/model-line-sources.json`)
- The body describes commit `f2ac6b7` (tree `ce404c67`), so it goes out in the same action as the code lane's force-push, never before it.
- Title stays `policy: pass the resolved target to the RemoteVM transport [sec:mid]`. SEC-KIND-XFAM/final has no entry for #263 or QubesOS/qubes-issues#10914.
- The body links the published proof page at tracker commit `d0b48fd4` directly and has no placeholder. Its folds are built from the files of that commit.
- Thread state: GITHUB-SNAPSHOT of 12:04:29 UTC on 15 Dec shows #263 unchanged since 14 Dec 04:39 UTC (no review; one comment, by the Codecov bot). If someone has written since, their request comes first.
- The older body edit `TIGHTEN-POSTS-20261214-r11-QubesOS-qubes-core-qrexec-263` is held by the orchestrator and is superseded by this text. I didn't touch it.

## Files (lab host, `RESUBMIT-PROSE-core-qrexec/`)

- `PR-263/body.md`: the text exactly as judged in round 5 (`rounds/round-5-body.md` is the same file). `src/visible.md`, `src/folds.json`, `src/trailer.md` and `notes/build_body.py` rebuild it from the proof folder.
- `PR-263/style-check.txt`: 0 failures, 1 warning (S6 on the `Models used:` line; the answer is in `NOTES.md`). `PR-263/render-check.txt`: 0 errors; its 27 warnings are "code block has no language" on plain log blocks.
- `PR-263/council.txt`: the council paths. `PR-263/PLAN.md`, `PR-263/round-1-RESPONSES.md` to `round-5-RESPONSES.md`; each RESPONSES file is also filed in its council round.
- `NOTES.md`: skills-loaded lines, what was read, each round, the answer to every checker warning, and the D6 table on the final body.

## Council rounds on this text

| Round | Kind | Author | Critics that answered | Result |
|---|---|---|---|---|
| 1 | plan | Claude Fable 5.2 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking, 7 points |
| 2 | prose | Claude Fable 5.2 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking, 5 points |
| 3 | prose | Claude Fable 5.2 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | clean; one non-blocking point was a D6 row 9 "no", so the text was revised |
| 4 | prose | Claude Opus 5.5 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (the Claude Fable 5.2 critic failed with an empty answer) | blocking, 1 point |
| 5 | prose, arbiter | Claude Opus 5.5 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (partly answered by Gemini 4 Neon) | clean |

Round 5's non-blocking points (the tense of "the RemoteVM the caller named", the agent of "names no target", an eight-word subject in the unit fold's note, an optional UUID wording) are answered and not applied, so the posted text is the artifact the council judged.

## Model record of this lane (from its transcripts, `notes/transcript-models-all.txt`)

| Step | Model | Record |
|---|---|---|
| plan, text of rounds 1 to 3, round 1 and 2 answers (14 Dec) | Claude Fable 5.2 | attempt 1: every turn with content on claude-fable-5-2 (routes anthropic and ai-gateway-anthropic). Its 9 turns on claude-opus-5-5 ended in errors and wrote nothing. Attempt 2 has only error turns. |
| round 3 answers, revision judged in round 4 (15 Dec) | Claude Opus 5.5 | attempt 3: every turn with content on claude-opus-5-5. Its 20 turns on claude-fable-5-1 ended in errors. |
| round 4 and 5 answers, revision judged in round 5, model-line check, queue update, this summary | Claude Opus 5.5 | this session: every turn with content on claude-opus-5-5, some through the ai-gateway-anthropic route (same model) |
| review of the text | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, Gemini 4 Carbon | council rounds 1 to 5 (table above); Gemini models only as critics |
| checks (style-check, render check, link check) | tools, run by Claude Opus 5.5 | `PR-263/style-check.txt`, `PR-263/render-check.txt` |

No Gemini model answered a turn of this lane, and no refusal fallback wrote any of its text. Finding, verification and patch in the model line come from `RESUBMIT-ATTRIB/attribution.json` and the code lane's record (its FACTS.md, "Model record").

## State left behind

No VM, lab or package swap was started. Both council watches have ended. Scratch stays in `/srv/lanes/RESUBMIT-PROSE-core-qrexec/work/` on the lane host (about 2 MB) and `/tmp/rpcq263/` on aws2 (round scripts and logs, copies in `notes/`).
