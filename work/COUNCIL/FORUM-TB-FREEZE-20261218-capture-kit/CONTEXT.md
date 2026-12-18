# Capture kit for a Tor Browser freeze: what the change must do

The kit (tb-freeze-capture.sh, with tbf_symbolize.py for our side) is given to one Qubes-Whonix user whose Tor Browser 16.0.4 sometimes starts frozen in a preloaded Whonix 18 disposable. They run it as "user" in a terminal of the frozen disposable and post the text report on a public forum. Whonix sets kernel.yama.ptrace_scope=3, so the kit can't use ptrace or gdb; it starts and saves Tor Browser's own Gecko profiler with SIGUSR1 and SIGUSR2. Nothing is committed to an upstream project: the kit lives in our public tracker's proof folder. The diff is against the version an independent verifier (Gemini 4 Neon) reviewed.

## What the verifier asked for (all must hold)

1. Replace the URL denylist with an allow-list for frame names: keep chrome:// and resource:// locations with query and fragment stripped, [System Principal], self-hosted, and static Gecko C++ label identifiers; every other frame name that isn't a hex address becomes <redacted>. It found leaks of uppercase schemes, spaces and parentheses in URLs, file:/ with one slash, about: URLs with queries, URLs after an underscore, bare home paths, page titles, host names and addresses.
2. A trap that deletes the raw profile on EXIT, INT and TERM.
3. Wait until the profile is complete before parsing it.
4. Exit non-zero, without printing "written:", when the capture or the parsing fails.
5. Skip threads that exit during the /proc loop (the old loop aborted under set -u).
6. Check that /proc/<pid>/comm is firefox.real before sending a signal (SIGUSR1's default action terminates a wrong process).
7. CPU times before and after the capture window, sorted by utime+stime (the old report showed cumulative utime only).
8. Guard the symbolizer's int(off, 16).

## Gecko facts the design relies on

- SIGUSR2 runs profiler_dump_and_stop() on a background thread: it writes the parent-process profile in place with std::ofstream to Downloads/profile_0_<pid>.json, then dispatches a main-thread runnable that gathers the child processes and writes the same path again, then stops the profiler (tools/profiler/core/platform.cpp, functions profiler_dump_and_stop and locked_profiler_save_profile_to_file: https://github.com/mozilla-firefox/firefox/blob/main/tools/profiler/core/platform.cpp). In a frozen browser the second write never comes; in a responsive one it follows within seconds (nsProfiler gathering re-arms a 1 s child timer while children make progress: tools/profiler/gecko/nsProfiler.cpp). Hence the kit deletes every copy for 20 s after SIGUSR2. If a frozen browser recovers much later, its queued second write can still land in Downloads of that disposable; the user powers the disposable off anyway, since that is the only remedy for the freeze.
- JavaScript frame names: the engine writes "FuncName (FileName:Line:Column)", "FileName:Line:Column" or "FileName" (js/src/vm/GeckoProfiler.cpp, allocProfileString), and the profile writer appends "[sourceIndex]"; the profiler front end parses them with /^(.*) \((.+?):([0-9]+)(?::([0-9]+))?\)(?:\[(\d+)\])?$/ and /^()(.+?):([0-9]+)(?::([0-9]+))?(?:\[(\d+)\])?$/ (firefox-devtools/profiler src/profile-logic/process-profile.ts).
- Label frames are a static C++ string, optionally followed by a space and a dynamic string. The kit reads only the parent process's main thread; web pages run in content processes.

## Tests so far

- kit_test.py runs the real kit against a stand-in firefox.real (11 cases: privacy sample with every leak class above, a responsive browser that writes twice, a slow write, a spinning main thread, threads that come and go, a decoy process with the same command line, a profile that never completes, no profile, the browser exiting during the capture, Ctrl+C during the capture, Ctrl+C before a late write). First run: 10 of 11 passed; browser-exits failed because an exited stand-in stays a zombie with comm firefox.real, so the kit waited 60 s. The kit now rejects zombie and dead states (is_browser), and that case passes in 10 s. Output of the first run: kit-test-output-first-run.txt.
- Live runs on bare-metal Qubes OS 4.3.2 in a fresh Whonix-Workstation 18 disposable (healthy browser, and a main thread made to spin with Marionette) are running now.
