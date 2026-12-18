# Plan: reply on the Whonix forum topic "Tor Browser frozen in preloaded disposable"

## Problem

user4199 reported that Tor Browser 16.0.4 sometimes starts frozen in a preloaded Whonix 18 disposable on Qubes OS 4.3, and asked burazicu for help on the Qubes forum. Patrick (Whonix developer) asked in the topic to debug to the root cause and draft an upstream report. We could not reproduce the freeze in over a hundred launches on a bare-metal Qubes OS 4.3.2 machine with the reporter's versions, so we have no root cause. We do have a way to capture the spinning thread's stacks without ptrace, checked on a synthetic spin. The reply has to tell the reporter that, rule out what we tested, and ask for one capture.

## Readers

- user4199: technical, runs an AI agent, sees the freeze every few weeks; needs the exact steps to capture and post the data.
- Patrick: wants the root cause and a project to report to; asked which VM settings would simplify debugging.
- Other readers: may hit the same freeze; need the workaround.

## Options

A. Short: two sentences of result, the capture steps with a link to the script, the workaround, the proof link. What was ruled out stays on the proof page only.
B. Medium: A, plus one short list of what was ruled out (sdwdate's backward step, pause length, a slow CPU, a late GUI daemon or monitor layout, software rendering, letterboxing, Firefox ESR, plain Debian), one sentence on why /proc/<pid>/io can't show a poll or futex loop, and one sentence on the gdb route in a template copy for Patrick's question.
C. Long: method, detector, per-batch numbers and side findings in the post itself.

## Trade-offs

- A is quickest to read, but the reporter's agent proposed sdwdate as the cause and would likely spend time re-testing it; Patrick's question about VM settings would go unanswered.
- B costs about ten more lines, saves duplicate testing, and answers both readers.
- C repeats the proof page and buries the one request (the capture).

## Preferred: B

Patrick's own posts in this forum are short, plain and technical, with commands in code blocks and no headings (topic 23768 and topic 23146, 300 to 650 characters each). He asked in this topic: "Any changed VM settings required to simplify your debug attempts, suggest and explain how." B answers that in one sentence and keeps the request to the reporter in front.

## Content rules

- First lines: not reproduced, in how many launches, and that the cause is still unknown.
- The capture: the script by name with the link, and the two signals it sends, in a code block; that it needs no root and no ptrace; that it drops page URLs and deletes the raw profile; ask the reporter to post the report.
- Workaround: preloading off for that disposable template (and the dom0 command when the global setting is used), clearly marked as unproven here.
- Leave out: lab details, the version table, KSM, side findings (empty monitor layout, tb-updater, watchdogs), per-batch numbers. They're on the proof page.
- No claim of a root cause or a fix. No upstream report yet: there is no project to report to.
- Discourse Markdown, plain paragraphs, code blocks for commands, no bold-label lists, no headings.
- Last line: the AI disclosure in the comment form, naming the models that did the tests and the text.

## Decision after round 1 (GPT 6.3 Astra)

B, shortened: observations instead of exclusions; the script as the only capture procedure (put it in the disposable template's home, post the filtered report, never the raw profile); counts filled from the final logs before writing, preloaded count first; the other tested conditions in one sentence; "I don't know yet which project should get the report"; dom0 labels on the workaround commands. Answers in round-1/RESPONSES.md.

## Decision after the verifier (18 Dec afternoon)

Same option B. Facts brought in line with the verifier's recount: 69 preloaded Whonix starts (30 with Tor, 17 of those with a backward clock step), 39 normal starts booted first and then given the same start command, bounds of about 4 % and 10 %, the new kit's timing and filter, power-off and removal of the script afterwards. Round 4 (cut pass and reader, GPT 6.3 Astra) was clean; the draft is its cut text. Answers in round-4/RESPONSES.md.

## Decision after round 5 (18 Dec evening)

Same option B. The proof page is published, so the reply links it once where the token was. The disclosure clause names each model's steps, including Gemini 4 Neon's review of the first and the final capture kit and GPT 6.3 Astra's review of the versions in between. Round 5 (granted by the orchestrator; cut pass and reader, GPT 6.3 Astra) was clean. Its 11 cuts all touched text that earlier rounds had reviewed, outside the two granted changes, so all were rejected and the draft is the round's input. Answers in round-5/RESPONSES.md.
