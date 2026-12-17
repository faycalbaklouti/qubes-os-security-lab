# sdwdate's suspend hook says it enters fail-closed mode, but the default firewall configuration keeps full mode [bug:low]

Before a Qubes OS suspend, sdwdate's suspend hook logs that it puts the Whonix firewall into fail-closed mode, but with the default configuration the firewall stays in full mode. The hook passes the mode as an environment variable. The firewall then reads its default configuration, which sets full mode and overrides it. Only the firewall's `--mode` option takes precedence over the configuration.

This matches the documented default, so it isn't a security issue. The default configuration says full mode is used and fail-closed mode is not, a choice made in 2017, a year after the hook was written. Users who opt in to fail-closed mode do get it after the hook runs, because their own setting wins. The call is dead code with a wrong log line. Whether the hook should force fail-closed mode for everyone is a design question for the Whonix developers.

The real `qubes.SuspendPreAll` service ran in a Whonix 18 workstation on bare-metal Qubes OS 4.3.2. With the default configuration the firewall reported full mode and its ruleset didn't change. With the opt-in it reported fail-closed mode. The proof folder `whonix18-time-sync-checks` has the logs.

Written with AI assistance: Gemini 4 Neon found it, Claude Opus 5.5 reproduced it and wrote this note, and nothing was checked by hand.
