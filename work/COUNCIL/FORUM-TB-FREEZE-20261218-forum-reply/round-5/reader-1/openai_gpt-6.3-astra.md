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
