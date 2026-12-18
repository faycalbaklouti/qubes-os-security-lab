# Council FORUM-TB-FREEZE-20261218-forum-reply, round 3 (reply, forums.whonix.org/t/23768), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut forum-reply.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 28 s |
| reader forum-reply.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## forum-reply.md

Cut text: `/srv/lanes/council/FORUM-TB-FREEZE-20261218-forum-reply/round-3/cut-forum-reply.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I started Tor Browser the way the app menu does, 77 times from preloaded disposables and 39 times from normal disposables." WITH "I used the app menu's launch method 77 times in preloaded disposables and 39 times in normal ones."
- REPLACE "A script in each disposable checked for freezes instead of relying on visual inspection." WITH "A script in each disposable checked for freezes, not my eyes."
- REPLACE "It also kept running with software rendering off, with letterboxing off, at 1024x768 and 1920x1200, and with a window resize in every launch." WITH "It also ran with software rendering off, with letterboxing off, at 1024x768 and 1920x1200, and with a resize every launch."
- REPLACE "To catch it next time, put tb-freeze-capture.sh from the proof page (folder capture-kit) into /home/user of whonix-workstation-18-dvm, so every new disposable has it." WITH "Copy tb-freeze-capture.sh from the proof page's capture-kit folder to /home/user in whonix-workstation-18-dvm so every new disposable has it."
- REPLACE "It uses Tor Browser's built-in profiler, which still works while the main thread is stuck." WITH "Tor Browser's built-in profiler works even when the main thread is stuck."
- REPLACE "The stacks and the user and system CPU times in the report show where the thread spends its time." WITH "The report's stacks and user and system CPU times show where the thread spends its time."
- REPLACE "With gdb and the Tor Project debug symbols installed, gdb as root prints the stack of the main thread with source lines." WITH "Install gdb and the Tor Project debug symbols. As root, gdb prints the main thread's stack with source lines."
- REPLACE "Also run in dom0 in that case:" WITH "Then also run in dom0:"

### Reader

1. Tor Browser sometimes freezes in preloaded Whonix disposables. The author couldn't reproduce it in 116 launches and provides a script to collect diagnostic information the next time it happens.

2. @user4199 reports Tor Browser freezing in preloaded Whonix disposables. The cause and the project responsible are still unknown.

3. No code fix is proposed. The reply provides a capture script, optional debugger instructions and an unverified workaround that disables preloading.

4. The author needs a thread profile from an actual freeze because the tests didn't reproduce it. The existing I/O counters can't distinguish certain kinds of loops. The script collects diagnostic information without requiring root and deletes the potentially sensitive raw profile.

5. There's nothing to merge. Before recommending the script, I'd check what information survives in the text report, whether capture works during the reported freeze and whether disabling preloading actually prevents it. I'd also want the working proof link in place of `PROOF_URL`.

6. I skimmed these sentences:

   > It also ran with software rendering off, with letterboxing off, at 1024x768 and 1920x1200, and with a resize every launch.

   > The same held for pauses from 30 seconds to 75 minutes, a CPU cap, a late GUI start, Firefox ESR and a plain Debian disposable.

   > In that copy, /etc/sysctl.d/99-tbf-debug-ptrace.conf with `kernel.yama.ptrace_scope=1` lifts Whonix's ptrace_scope=3 for root at the next boot.

   > Install gdb and the Tor Project debug symbols.

   > As root, gdb prints the main thread's stack with source lines.

7. There's no “Testing and verification” section. I'd open the proof page to inspect the capture script and an example report before asking a user to run it and share the output.
