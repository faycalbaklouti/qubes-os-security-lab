# Council FORUM-TB-FREEZE-20261218-forum-reply, round 4 (reply, forums.whonix.org/t/23768), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut forum-reply.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 62 s |
| reader forum-reply.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 42 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## forum-reply.md

Cut text: `/srv/lanes/council/FORUM-TB-FREEZE-20261218-forum-reply/round-4/cut-forum-reply.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I still don't know the cause or which project should get the report." WITH "I don't yet know the cause or where to report it."
- REPLACE "Tor Browser started 69 times from preloaded Whonix disposables, the way the app menu starts it, and never froze." WITH "None of 69 Tor Browser starts in preloaded Whonix disposables using the app menu's launch method froze."
- REPLACE "Another 39 starts in normal disposables, booted first and then given the same start command, didn't freeze either." WITH "All 39 starts in normal disposables also worked with the same command after boot."
- REPLACE "A script in each disposable checked for freezes, not my eyes." WITH "A script in each disposable checked for freezes."
- REPLACE "In 17 of the 30 preloaded starts with Tor, sdwdate set the clock back by 15 to 172 seconds shortly after Tor Browser started, and it kept running." WITH "In 17 of those 30 starts, sdwdate moved the clock back 15 to 172 seconds shortly after launch without freezing Tor Browser."
- REPLACE "It also ran with software rendering off, with letterboxing off, at 1024x768 and 1920x1200, and with a resize every start." WITH "It also ran with software rendering off, letterboxing off, at 1024x768 and 1920x1200, and with a resize every start."
- REPLACE "When Tor Browser is frozen, open a terminal in that disposable and run, as user:" WITH "When Tor Browser freezes, run this as user in that disposable's terminal:"
- REPLACE "The raw profile can contain the URLs of your open tabs. So the script writes only a short text report, ~/tb-freeze-report.txt." WITH "The raw profile can contain open tab URLs, so the script saves only a short report, ~/tb-freeze-report.txt."
- REPLACE "In it, every frame name that isn't the browser's own code becomes <redacted>." WITH "Frame names outside the browser's own code become <redacted>."
- REPLACE "The script deletes the raw profile, also when it fails or you stop it." WITH "The script deletes the raw profile even if it fails or you stop it."
- REPLACE "Once you have a report, delete the script from whonix-workstation-18-dvm again." WITH "Afterward, delete the script from whonix-workstation-18-dvm."
- REPLACE "Your agent's reading of /proc/<pid>/io can't rule out a loop of poll or futex calls, because that file counts only read and write calls." WITH "Your agent can't rule out a poll or futex loop from /proc/<pid>/io, which counts only reads and writes."
- REPLACE "The report's stacks, and the user and system CPU time of each thread, show where the thread spends its time." WITH "The stacks and per-thread user and system CPU times show where the time goes."
- REPLACE "For a full debugger, use a copy of the template, not the one in daily use." WITH "For full debugging, use only a copy of your daily template."
- REPLACE "Until the cause is known, turning preloading off should avoid the freeze, because you've only seen it in preloaded disposables. Tor Browser will start more slowly." WITH "Since you've seen the freeze only in preloaded disposables, disabling preloading should avoid it for now but will slow Tor Browser startup."

### Reader

1. The author couldn't reproduce a reported Tor Browser freeze in preloaded Whonix disposables. They offer a script to capture diagnostic information during the next freeze and suggest disabling preloading as a temporary workaround.

2. Tor Browser freezes for the reporter when launched in a preloaded Whonix disposable. The cause and the conditions needed to reproduce it remain unknown.

3. No fix is proposed. The script collects a browser profile, saves a short redacted report and deletes the raw profile. The reply also gives separate instructions for debugging and disabling preloading.

4. The author needs evidence from an affected machine because their tests never reproduced the freeze. Thread stacks and CPU times can reveal where the browser is stuck when I/O counters cannot. Redaction limits exposure of browsing information.

5. There's nothing to merge. Before recommending the script, I'd inspect its redaction and cleanup paths, check a sample report for identifying information, and verify the proof link, which still says `PROOF_URL`. I'd also ask whether the scripted freeze detector would catch the reporter's actual symptoms.

6. I would have skimmed these sentences:

   > So on a machine like this one, the freeze hits fewer than about 4 % of preloaded starts, or 10 % if it needs working Tor (95 % bounds), or it needs something this machine lacks.

   > It also ran with software rendering off, letterboxing off, at 1024x768 and 1920x1200, and with a resize every start.

   > The same held for pauses from 30 seconds to 75 minutes, a CPU cap, a late GUI start, Firefox ESR and a plain Debian disposable.

   > Written with AI assistance (Claude Opus 5.5 ran the tests and wrote the scripts and this text, Gemini 4 Neon repeated the tests, and GPT 6.3 Astra reviewed the scripts and the text).

7. There is no “Testing and verification” section to open. I'd follow the proof link to inspect the capture script and its sample output before asking someone to run it in a browser containing private tabs.
