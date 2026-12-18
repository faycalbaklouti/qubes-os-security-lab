# Council FINDINGS-FORUM-TB-FREEZE-20261218, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut tor-browser-preloaded-freeze-2026-12-18.md: openai/gpt-6.3-astra | 26 cuts applied, 0 not found | - | - | 56 s |
| reader tor-browser-preloaded-freeze-2026-12-18.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |
| cut README.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 41 s |
| reader README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 26 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## tor-browser-preloaded-freeze-2026-12-18.md

Cut text: `/srv/lanes/council/FINDINGS-FORUM-TB-FREEZE-20261218/round-2/cut-tor-browser-preloaded-freeze-2026-12-18.md` (26 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In 116 browser starts on a bare-metal Qubes OS 4.3.2 machine with the reporter's versions, and 20 more on a second machine, no browser froze." WITH "No browser froze in 116 starts on one machine or 20 on another."
- REPLACE "Instead, the audit publishes the test record and a capture kit that can get the missing stack on the reporter's machine. Three small side issues stay here as tracker notes." WITH "This page includes the test record, a kit to capture the missing stack on the reporter's machine and three tracker notes."
- REPLACE "Tor Browser sometimes starts frozen in a preloaded Whonix disposable: the window ignores input and never repaints, and its main thread spins" WITH "Tor Browser starts frozen: the window ignores input, never repaints and the main thread spins"
- REPLACE "tested only with steps after the start, without reproducing: a backward step came after the start in 17 of 30 preloaded Tor Browser starts with Tor, and 24 normal starts got a manual step soon after the launch" WITH "no freeze; only post-launch steps tested, 17 of 30 preloaded Tor Browser starts with Tor and 24 manual steps in normal starts"
- REPLACE "Both `bug:low` tags are proposals. Neither note goes upstream, so neither had a separate priority review." WITH "Both `bug:low` tags are proposals without separate priority review because the notes stay here."
- REPLACE "The reporter also posted a report by their AI agent." WITH "The reporter also shared their AI agent's findings."
- REPLACE "The main thread of the browser runs at about 60 % CPU from the start, with almost no system calls counted in `/proc/<pid>/io`." WITH "From launch, the main thread uses about 60 % CPU, with almost no system calls in `/proc/<pid>/io`."
- REPLACE "An automated detector in each disposable [judged every start][p-judged]. It calls a start frozen when two things hold. The window doesn't answer a `_NET_WM_PING` within 5 s, and the main thread uses 30 % CPU or more with at most 2 voluntary context switches in those 5 s." WITH "An automated detector in each disposable [marked a start frozen][p-judged] if the window missed a `_NET_WM_PING` and the main thread used at least 30 % CPU with at most 2 voluntary context switches over the same 5 s."
- REPLACE "The detector looked once per start: 12 to 60 s after the browser started, in the 96 starts that logged that time." WITH "The detector checked once per start, 12 to 60 s after launch in the 96 starts with timestamps."
- REPLACE "With no freeze in 69 preloaded Tor Browser starts in Whonix, a freeze rate above about 4.3 % per start is unlikely on the first machine (95 % upper bound, 3 in 69). For the 30 of them with working Tor, the bound is 10 %." WITH "On the first machine, the approximate 95 % upper bound on the freeze rate was 4.3 % for preloaded Tor Browser in Whonix (3 in 69) and 10 % for the 30 starts with working Tor."
- REPLACE "The table script generates [`rates.md`][rates] from the logs, one row per batch." WITH "The script generates [`rates.md`][rates] from the logs, one row per batch."
- REPLACE "The reporter has seen the freeze only in preloaded disposables. Turning preloading off for that disposable template should avoid it, at the cost of slower starts." WITH "The reporter saw freezes only with preloading. Disabling it for that template should avoid them but slows starts."
- REPLACE "Its two verdicts, in the [mirror of the working data][work], asked for corrections and then confirmed them in the published records. This page and the proof folders use the corrected counts." WITH "Its [two verdicts][work] requested and confirmed the corrections below, now reflected here and in the proof folders."
- REPLACE "The script sends SIGUSR1 to start the built-in profiler of Tor Browser and SIGUSR2 ten seconds later to save the profile." WITH "The script sends SIGUSR1 to start Tor Browser's profiler and SIGUSR2 ten seconds later to save the profile."
- REPLACE "For the 5 seconds before profiling, it records the state and context switches of the main thread and the CPU times of the five busiest threads." WITH "In the 5 s before profiling, it records the main thread's state and context switches and the five busiest threads' CPU times."
- REPLACE "Thread names stay only if they are on a list of 55 seen in this build." WITH "The kit keeps only 55 thread names seen in this build."
- REPLACE "It still names the libraries of the browser and their build IDs, so the reporter should read it before posting it." WITH "It includes browser libraries and their build IDs, so the reporter should read it before posting."
- REPLACE "A browser that recovers later can still write one after that, so the reporter should power the disposable off afterwards." WITH "A browser that recovers later can still write another copy, so the reporter should then power off the disposable."
- REPLACE "On a healthy browser, the main thread was idle in `PollWrapper` in 9,214 of 9,222 samples. On a main thread made to spin, 8,962 of 9,491 samples pointed at the looping line." WITH "The healthy main thread was idle in `PollWrapper` in 9,214 of 9,222 samples. With an induced spin, 8,962 of 9,491 samples pointed at the loop."
- REPLACE "An extra test call sent an empty layout. The table leaves those starts out ([side observations][p-side])." WITH "The table excludes these [empty-layout test calls][p-side]."
- DELETE "The code suggests dom0 could also send an empty layout."
- REPLACE "A normal tb-updater run creates the folder, so this hit only the Tor Browser that the lab put in place by hand." WITH "A normal tb-updater run creates the folder, so only the lab's manual Tor Browser installation was affected."
- REPLACE "At unpause the clock of the qube jumps by the pause length, and systemd killed privleapd by its 10-second watchdog in some starts. The watchdog killed it in 2 of 53 preloaded Whonix starts on the first machine and 5 of 20 on the second, all five after 30 s pauses." WITH "At unpause the qube's clock jumps by the pause length. The 10-second systemd watchdog killed privleapd in 2 of 53 preloaded Whonix starts on the first machine and 5 of 20 on the second, all five after 30 s pauses."
- REPLACE "So it doesn't happen at every unpause, which points to a race." WITH "The intermittent kills suggest a race."
- REPLACE "A backward clock step just before the browser starts, the timing the report names: every backward step in the counted runs came after the launch." WITH "A backward clock step just before launch, as reported. All counted steps came after launch."
- REPLACE "Both machines ran Qubes OS 4.3.2 on bare metal with KSM off, so memory merging didn't change start-up timing." WITH "Both machines ran Qubes OS 4.3.2 on bare metal with KSM off."

### Reader

1. This is an investigation into an intermittent Tor Browser startup freeze in preloaded Whonix disposables. Two machines failed to reproduce it, so the report provides a way for the affected user to capture the missing evidence and records three separate reliability problems.

2. A Qubes-Whonix user sometimes gets a Tor Browser 16.0.4 window that ignores input and stops repainting while its main thread consumes CPU. They have to power off the disposable and start another.

3. It publishes the test results and a script that captures the browser's main-thread stacks without root or ptrace. It also documents an unverified workaround and three tracker findings. There is no fix for the reported freeze.

4. The cause is unknown, and Whonix blocks the usual debugger attachment. Gecko's built-in profiler can collect stacks even when the main thread is stuck, so the reporter can capture evidence that the lab couldn't obtain.

5. I'd check the capture kit's privacy guarantees, particularly whether a late profile write can leave sensitive data behind. I'd also ask whether the freeze-rate estimates account for the single observation per start and the six CPU-capped runs where the detector couldn't meet its CPU threshold. Can the next experiment reproduce the reported clock step **before** launch?

6. I would have skimmed these sentences:

   > Both `bug:low` tags are proposals without separate priority review because the notes stay here.

   > The script generates [`rates.md`][rates] from the logs, one row per batch.

   > A second model family confirmed zero freezes in the 116 logged starts and ran 20 more on the second machine.

   > Its [two verdicts][work] requested and confirmed the corrections below, now reflected here and in the proof folders.

   > Written with AI assistance: Claude Opus 5.5 ran the tests, wrote the scripts, the capture kit and this page, and recounted its numbers from the logs, Gemini 4 Neon checked the records, repeated the test on the second machine and reviewed the final kit, GPT 6.3 Astra reviewed the earlier kit versions and this page, and no person re-ran the tests.

7. There is no collapsed “Testing and verification” section in the rendered text. I'd open the linked detector and capture-kit checks because the negative result depends on what the detector can catch, and the reporter needs to know what is safe to share.

## README.md

Cut text: `/srv/lanes/council/FINDINGS-FORUM-TB-FREEZE-20261218/round-2/cut-README.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "On different hardware, this batch repeats the test of a reported start-up freeze in the [main proof folder](../whonix__tor-browser__preloaded-disposable-freeze/README.md)." WITH "This batch retested the [reported start-up freeze](../whonix__tor-browser__preloaded-disposable-freeze/README.md) on different hardware."
- DELETE " (`logs/screen-batch.log`)"
- REPLACE "the VGA output of the management controller rejected 1920x1080" WITH "the management controller's VGA output rejected 1920x1080"
- REPLACE "After each 30 s pause, the runner started the browser with the service call of the app menu:" WITH "After each 30 s pause, the runner used the app menu's service call to start the browser:"
- REPLACE "Because the host name of this dom0 wasn't `dom0`, qvm-start-daemon didn't treat it as the GUI domain of the qubes." WITH "Because dom0's host name wasn't `dom0`, qvm-start-daemon didn't recognise it as the qubes' GUI domain."
- REPLACE "At unpause, systemd killed privleapd by its 10-second watchdog in 5 of the 20 starts (runs 10, 11, 15, 18 and 19)." WITH "At unpause, systemd's 10-second watchdog killed privleapd in 5 of 20 starts (runs 10, 11, 15, 18 and 19)."
- REPLACE "The qube kernel and the 1920x1080 screen of the reporter." WITH "The reporter's qube kernel and 1920x1080 screen."
- REPLACE "Only two names differ from the raw files: `ws-dvm` replaces the disposable template name, and `amd` replaces the host name in the batch label and file names." WITH "Only two names changed: `ws-dvm` replaces the disposable template name, and `amd` replaces the host name in the batch label and file names."

### Reader

1. A second test on AMD Zen 5 hardware tried to reproduce a reported Tor Browser startup freeze in preloaded Whonix disposables. All 20 starts passed the responsiveness check about 16 seconds after launch.

2. A user reported that Tor Browser freezes at startup in preloaded Whonix disposables. The test didn't reproduce that freeze, although the systemd watchdog killed `privleapd` in five runs.

3. It adds a test report and logs from a different machine. It proposes no software fix.

4. The authors wanted to see whether the freeze also occurred on different hardware. Reusing the earlier runner and detector makes the results easier to compare.

5. I'd check the detector criteria and the 20 log records. When did the reporter see the freeze relative to startup and clock synchronization? A single early check without Tor or a clock adjustment could miss it.

6. I skimmed these sentences:
   - “The detector used the same criteria for each start.”
   - “Only two names changed: `ws-dvm` replaces the disposable template name, and `amd` replaces the host name in the batch label and file names.”
   - “Written with AI assistance: Gemini 4 Neon ran this batch and checked its numbers, Claude Opus 5.5 wrote this page and recounted the numbers from the logs, and no person re-ran the test.”

7. There's no “Testing and verification” section to open. The test setup, results and limitations are already visible. I'd follow the detector criteria link to understand exactly what counted as a freeze.
