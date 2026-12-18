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
