# Council FINDINGS-FORUM-TB-FREEZE-20261218, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut tor-browser-preloaded-freeze-2026-12-18.md: openai/gpt-6.3-astra | 34 cuts applied, 0 not found | - | - | 59 s |
| reader tor-browser-preloaded-freeze-2026-12-18.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |
| cut README.md: openai/gpt-6.3-astra | 16 cuts applied, 0 not found | - | - | 37 s |
| reader README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 44 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## tor-browser-preloaded-freeze-2026-12-18.md

Cut text: `/srv/lanes/council/FINDINGS-FORUM-TB-FREEZE-20261218/round-1/cut-tor-browser-preloaded-freeze-2026-12-18.md` (34 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The freeze didn't happen here."
- REPLACE "So this audit found no root cause and no responsible project, and nothing went upstream." WITH "The cause and responsible project remain unknown, so nothing went upstream."
- REPLACE "Instead, it publishes the test record and a capture kit that can get the missing stack on the reporter's machine." WITH "The test record includes a kit to capture the missing stack on the reporter's machine."
- DELETE "Three small side issues stay here as tracker notes."
- REPLACE "Hypothesis 1 of the report: a start-up race in this Tor Browser build" WITH "Hypothesis 1: a start-up race in this Tor Browser build"
- REPLACE "seen in 2 of 53 preloaded Whonix starts on one machine and 5 of 20 on the other, so not at every unpause" WITH "seen in 2 of 53 preloaded Whonix starts on one machine and 5 of 20 on the other"
- REPLACE "This page proposes the two `bug:low` tags. No separate priority review judged them, because neither note goes upstream." WITH "Both `bug:low` tags are proposals. Neither note goes upstream, so neither had a separate priority review."
- REPLACE "Their only way out is to power the disposable off and open a new one." WITH "They have to power off the disposable and open another."
- DELETE "The report names three possible causes, the hypotheses in the table above."
- REPLACE "A Whonix developer asked in the topic for the root cause and for VM settings that make debugging easier." WITH "A Whonix developer asked for the root cause and VM settings that simplify debugging."
- REPLACE "A detector in each disposable judged every start, not a person ([how a start is judged][p-judged]). It calls a start frozen when two things hold." WITH "An automated detector in each disposable [judged each start][p-judged] frozen under two conditions."
- DELETE "On a main thread made to loop on purpose, it said frozen."
- REPLACE "[`rates.md`][rates] has one row per batch, and the table script prints it from the logs." WITH "The table script generates [`rates.md`][rates] from the logs, one row per batch."
- REPLACE "The workaround wasn't proven here, because the freeze never happened." WITH "The workaround remains unverified because no freeze occurred."
- REPLACE "A second model family checked the first records against the raw logs and found no freeze in any of the 116 starts. The same check also ran the 20 starts on the second machine." WITH "A second model family confirmed zero freezes in the 116 logged starts and ran 20 more on the second machine."
- REPLACE "Its first verdict asked for corrections, and its second verdict confirmed them in the published records. Both verdicts are in the [mirror of the working data][work]." WITH "The [two verdicts][work] requested corrections and then confirmed them in the published records."
- REPLACE "Where the first record and the second check disagreed, this page and the proof folders use the counts of the second check." WITH "This page and the proof folders use the corrected counts."
- REPLACE "The missing piece is a stack of the spinning main thread from a real freeze. [`tb-freeze-capture.sh`][p-kit] gets one without ptrace and without root, in about 35 seconds." WITH "[`tb-freeze-capture.sh`][p-kit] can capture the spinning main thread's stack during a real freeze in about 35 seconds without ptrace or root."
- REPLACE "The script sends the browser SIGUSR1, which starts the built-in profiler of Tor Browser, and SIGUSR2 ten seconds later, which saves the profile." WITH "The script sends SIGUSR1 to start Tor Browser's built-in profiler and SIGUSR2 ten seconds later to save the profile."
- REPLACE "The report in `~/tb-freeze-report.txt` holds the versions, and the state and context switches of the main thread from the 5 seconds before the profiler starts. The report also holds the CPU times of the five busiest threads from those 5 seconds, and the five most common stacks of the main thread." WITH "`~/tb-freeze-report.txt` lists versions and the main thread's five most common stacks. For the 5 seconds before profiling, it records the main thread's state and context switches and the five busiest threads' CPU times."
- REPLACE "In the stacks only three kinds of frame names stay, and every other one becomes `<redacted>`:" WITH "The kit replaces all frame names with `<redacted>` except:"
- REPLACE "Thread names stay only when they are on a list of 55 names seen in this build." WITH "The kit keeps only 55 thread names seen in this build."
- REPLACE "The script deletes the raw profile, which can hold the URLs of open tabs, also when it fails or the user stops it." WITH "The script deletes the raw profile even on failure or interruption because it can contain open tabs' URLs."
- REPLACE "An offline harness passed all 24 of its cases. 23 of them run the script against a stand-in browser, from private frame names to Ctrl+C at the wrong moment, and one checks the symbolizer." WITH "All 24 offline checks passed: 23 used a stand-in browser to test cases including private frame names and Ctrl+C, and one checked the symbolizer."
- REPLACE "The test caused this itself, with an extra layout call that didn't pass its input." WITH "An extra test call sent an empty layout."
- REPLACE "Reading the code suggests that dom0 could send that empty input too." WITH "The code suggests dom0 could also send an empty layout."
- REPLACE "In tb-updater 48.5-1, `tb-updater-dispvm.service` fails when the template has no `/var/cache/tb-binary/.cache/tb`, and preloading then aborts." WITH "`tb-updater-dispvm.service` fails and preloading aborts when the template lacks `/var/cache/tb-binary/.cache/tb`."
- REPLACE "That happened in 2 of 53 preloaded Whonix starts on the first machine. On the second machine it happened in 5 of 20 starts, all after 30 s pauses." WITH "The watchdog killed it in 2 of 53 preloaded Whonix starts on the first machine and 5 of 20 on the second, all five after 30 s pauses."
- DELETE "No freeze in these runs doesn't exclude a rarer one."
- DELETE "The rows below are checks of the method and the kit."
- REPLACE "The 1920x1080 screen of the reporter: neither machine accepts that mode, so the tests used 1920x1200 and 1024x768." WITH "The reporter's 1920x1080 mode: neither machine supports it. Tests used 1920x1200 and 1024x768."
- REPLACE "A browser that has run for a while may have thread names that come out as `<redacted>`, because the list comes from freshly started browsers." WITH "Longer runs may show `<redacted>` for thread names absent from freshly started browsers."
- REPLACE "The first machine did all 116 starts, the kit runs and the gdb route. The second did the 20 starts of the second check." WITH "The first machine ran 116 starts, the kit and the gdb checks; the second ran 20 starts."
- DELETE "An offline harness tested the kit, and the dom0 path of the monitor layout note is source reading only."

### Reader

1. A Qubes-Whonix user reported intermittent Tor Browser freezes when opening preloaded disposables. The investigation couldn't reproduce the freeze on either test machine, so it provides a tool to capture the browser's stack when it happens to the reporter.

2. Tor Browser 16.0.4 sometimes opens with an unresponsive window that ignores input and stops repainting. Its main thread consumes about 60% CPU. The reporter has to shut down the disposable and open another. No other affected users were identified.

3. The change documents the investigation and adds a capture kit that uses Gecko's built-in profiler without root or ptrace. It also describes an unverified workaround and records three separate reliability problems. It doesn't fix the reported freeze.

4. Whonix blocks ptrace, and the investigators couldn't reproduce the freeze themselves. Gecko handles profiling requests on a background thread, which lets the reporter collect a stack even when the main thread is stuck.

5. I'd check whether the detector can distinguish a freeze when the disposable is capped at 25% of one core, given its 30% CPU threshold. I'd also ask whether the clock hypothesis was actually tested as stated: the hypothesis says *before* startup, but the observed clock adjustments came *after*. Finally, I'd check the capture kit's privacy guarantees, especially what happens if Gecko writes another raw profile after the 20-second cleanup window.

6. I would have skipped these sentences:

   > Both `bug:low` tags are proposals. Neither note goes upstream, so neither had a separate priority review.

   > The table script generates [`rates.md`][rates] from the logs, one row per batch.

   > The [two verdicts][work] requested corrections and then confirmed them in the published records. This page and the proof folders use the corrected counts.

   > The first machine ran 116 starts, the kit and the gdb checks; the second ran 20 starts.

   I also skimmed most of the correction table because the preceding sections already give the corrected figures.

7. There is no “Testing and verification” fold in the rendered text. I'd open the linked detector and capture-kit checks because the negative result depends on what the detector can catch, and the reporter needs to know what the kit might disclose.

## README.md

Cut text: `/srv/lanes/council/FINDINGS-FORUM-TB-FREEZE-20261218/round-1/cut-README.md` (16 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Tor Browser 16.0.4 started normally in all 20 preloaded Whonix-Workstation 18 disposables on a bare-metal AMD Zen 5 machine with Qubes OS 4.3.2." WITH "Tor Browser 16.0.4 started normally in all 20 preloaded Whonix-Workstation 18 disposables."
- REPLACE "This batch repeats, on other hardware, the reproduction attempt in the [main proof folder](../whonix__tor-browser__preloaded-disposable-freeze/README.md). That attempt answers a forum report of Tor Browser starting frozen in such disposables." WITH "This batch repeats the [main proof folder](../whonix__tor-browser__preloaded-disposable-freeze/README.md) test of a reported startup freeze on different hardware."
- REPLACE "6.18.66-2.fc41, since this machine doesn't have the 6.18.64-1 of the reporter" WITH "6.18.66-2.fc41 (the reporter's 6.18.64-1 was unavailable)"
- REPLACE "1920x1200, because the VGA output of the management controller rejected 1920x1080 (`logs/screen-batch.log`)" WITH "1920x1200 (the management controller's VGA output rejected 1920x1080; `logs/screen-batch.log`)"
- REPLACE "The batch used the runner and the detector of the main proof folder unchanged, with" WITH "The batch used the same runner and detector as the main test, with"
- REPLACE "The runner paused each preload for 30 s, and each start then used the same service call as the app menu:" WITH "After each 30 s pause, the runner used the app menu's service call:"
- REPLACE "The detector judged each start as the main folder describes in [How a start is judged](../whonix__tor-browser__preloaded-disposable-freeze/README.md#how-a-start-is-judged)." WITH "The detector used the [same criteria for each start](../whonix__tor-browser__preloaded-disposable-freeze/README.md#how-a-start-is-judged)."
- REPLACE "This dom0 has a host name other than `dom0`, so qvm-start-daemon didn't take it for the GUI domain of the qubes. For the batch, a wrapper started the stock qvm-start-daemon with its local name set to `dom0`, without changing any file in dom0." WITH "Because the host name wasn't `dom0`, qvm-start-daemon didn't recognize the GUI domain. A wrapper ran the stock daemon with its local name set to `dom0` without editing dom0 files."
- REPLACE "Colours in the area a resize added" WITH "Colours in the newly exposed area"
- REPLACE "CPU of the main thread" WITH "Main thread CPU"
- REPLACE "Check after the browser started" WITH "Time from start to check"
- DELETE "Tor Browser started normally in those 5 too."
- REPLACE "Tor: the gateway wasn't connected to Tor, so sdwdate never set the clock back after the browser started." WITH "Tor and an sdwdate clock step back after browser startup."
- REPLACE "Pauses other than 30 s, the other conditions of the main folder, and a freeze that begins after the single check of each start." WITH "Other pause lengths, the main test's other conditions and freezes after the single check per start."
- REPLACE "`logs/amd-preload-p30-1200.out` has the one-line result of the runner per start." WITH "`logs/amd-preload-p30-1200.out` has one result line per start."
- REPLACE "These are the raw files of the second check, with two names replaced and every other byte unchanged. The throwaway disposable template is called `ws-dvm`, and the batch label and the file names say `amd` instead of the host name of the machine." WITH "Only two names differ from the raw files: `ws-dvm` replaces the disposable template name, and `amd` replaces the host name in the batch label and file names."

### Reader

1. This records an attempt to reproduce a reported Tor Browser startup freeze in preloaded Whonix disposables on AMD Zen 5 hardware. All 20 browser windows responded at the single check about 16 seconds after launch, even though the privleapd watchdog fired in five runs.

2. A user reported that Tor Browser freezes on startup in a preloaded Whonix disposable. The text doesn't say how often it happens or what the freeze looks like to the user.

3. It adds a second set of test results and logs from different hardware. It doesn't change Tor Browser or Qubes OS.

4. Reusing the original runner and detector makes the results comparable across machines. The text doesn't explain why the test omitted Tor or whether the reporter saw a clock step before the freeze.

5. I'd check the original report for when the freeze appeared. Would the single check at 16 seconds have caught it? I'd also check whether the logs confirm that all 20 launches used preloaded qubes and whether the missing clock adjustment could explain the difference from the report.

6. I would have skimmed these sentences:
   - “A second model family ran this batch while it checked the first records.”
   - “Only two names differ from the raw files: `ws-dvm` replaces the disposable template name, and `amd` replaces the host name in the batch label and file names.”
   - “Written with AI assistance: Gemini 4 Neon ran this batch and checked its numbers, Claude Opus 5.5 wrote this page and recounted the numbers from the logs, and no person re-ran the test.”

7. There is no “Testing and verification” fold. The results and limitations are already visible. I'd open the linked detector criteria to see exactly what counted as a freeze.
