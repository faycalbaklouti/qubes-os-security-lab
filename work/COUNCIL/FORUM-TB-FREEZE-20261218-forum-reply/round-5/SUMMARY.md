# Council FORUM-TB-FREEZE-20261218-forum-reply, round 5 (reply, forums.whonix.org/t/23768), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut forum-reply.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 37 s |
| reader forum-reply.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## forum-reply.md

Cut text: `/srv/lanes/council/FORUM-TB-FREEZE-20261218-forum-reply/round-5/cut-forum-reply.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "None of 69 Tor Browser starts in preloaded Whonix disposables using the app menu's launch method froze." WITH "Tor Browser never froze in 69 starts in preloaded Whonix disposables using the app menu's launch method."
- REPLACE "In 30 of those starts the Whonix-Gateway had working Tor, so sdwdate ran as on a real system." WITH "In 30 starts the Whonix-Gateway had working Tor, so sdwdate ran normally."
- REPLACE "So on a machine like this one, the freeze hits fewer than about 4 % of preloaded starts, or 10 % if it needs working Tor (95 % bounds), or it needs something this machine lacks." WITH "On similar machines, the 95 % upper bounds are about 4 % of preloaded starts, or 10 % if the freeze requires working Tor. It may need something this machine lacks."
- REPLACE "In 17 of those 30 starts, sdwdate moved the clock back 15 to 172 seconds shortly after launch without freezing Tor Browser." WITH "In 17 of those 30 starts, sdwdate moved the clock back 15 to 172 seconds shortly after launch."
- REPLACE "Manual 120-second clock steps back and forward in 24 normal disposable starts didn't freeze it either." WITH "Manual 120-second clock steps in both directions caused no freeze in 24 normal disposable starts."
- REPLACE "When Tor Browser freezes, run this as user in that disposable's terminal:" WITH "When it freezes, run as user in that disposable's terminal:"
- REPLACE "Tor Browser's built-in profiler works even when the main thread is stuck." WITH "The built-in profiler works even with the main thread stuck."
- REPLACE "The raw profile can contain open tab URLs, so the script saves only a short report, ~/tb-freeze-report.txt." WITH "The raw profile can contain open tab URLs, so the script keeps only a short report, ~/tb-freeze-report.txt."
- REPLACE "When I deliberately made Tor Browser spin, the report identified the looping line." WITH "In a deliberate Tor Browser loop, the report identified the looping line."
- REPLACE "@Patrick, capture needs no VM changes. For full debugging, use only a copy of your daily template." WITH "@Patrick, only full debugging needs VM changes. Use a copy of your daily template."
- REPLACE "I couldn't verify the workaround because it never froze here." WITH "I couldn't verify this workaround."

### Reader

1. The author couldn't reproduce a reported Tor Browser freeze in preloaded Whonix disposables. They provide a script to capture diagnostic information during the next freeze and suggest disabling preloading as an unverified workaround.

2. Tor Browser 16.0.4 sometimes freezes for the reporter when launched in a preloaded Whonix disposable. The cause is unknown.

3. No software fix is proposed. The capture script collects a browser profile and per-thread CPU data, removes potentially sensitive details and saves a short report for the reporter to share.

4. The author couldn't reproduce the freeze in 69 preloaded starts. Capturing stacks and CPU times during an actual freeze could distinguish a busy loop from a blocked thread without requiring root or changing VM settings.

5. There's nothing to merge. Before recommending the script, I'd check its redaction and cleanup on interruption, whether it captures useful data when the browser is blocked rather than looping, and whether the global workaround affects other disposable templates. I'd also ask what justifies extending the statistical bounds to similar machines.

6. I would have skimmed these sentences:

   > It ran your Tor Browser 16.0.4 on the November 2026 Whonix 18 templates, with qube kernel 6.18.64-1 and qubes-gui-agent 4.3.21.

   > On similar machines, the 95 % upper bounds are about 4 % of preloaded starts, or 10 % if the freeze requires working Tor.

   > It may need something this machine lacks.

   > It also ran with software rendering off, letterboxing off, at 1024x768 and 1920x1200, and with a resize every start.

   > The same held for pauses from 30 seconds to 75 minutes, a CPU cap, a late GUI start, Firefox ESR and a plain Debian disposable.

   > Written with AI assistance (Claude Opus 5.5 ran the tests and wrote the scripts and this text, Gemini 4 Neon repeated the tests on a second machine and reviewed the records and the first and final versions of the capture kit, GPT 6.3 Astra reviewed the versions in between and shortened and reviewed this text, and nothing was checked by hand).

7. There is no “Testing and verification” section to open. I'd follow the proof link to inspect the capture script and its privacy checks before asking a Whonix user to run it and publish the report.
