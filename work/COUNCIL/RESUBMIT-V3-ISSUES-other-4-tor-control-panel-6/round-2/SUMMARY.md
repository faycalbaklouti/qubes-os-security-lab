# Council RESUBMIT-V3-ISSUES-other-4-tor-control-panel-6, round 2 (prose, Kicksecure/tor-control-panel), author Claude Fable 5.1 (prose_writer.py), edits by Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 37 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 33 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-4-tor-control-panel-6/round-2/cut-body.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "`leaprun tcp-write-torrc`, which the panel uses to save its Tor configuration as root, writes the new configuration to /usr/local/etc/torrc.d/40_tor_control_panel.conf and exits 0 even when its own checks fail. A configuration that Tor then refuses to load gets saved." WITH "The panel's root helper `leaprun tcp-write-torrc` saves configurations Tor refuses to load and exits 0 even when its checks fail."
- REPLACE "on every call, for plain ASCII configurations too." WITH "on every call, even for plain ASCII."
- REPLACE "the script prints the error but doesn't exit, so `mv` puts the file in place." WITH "the script prints the error but continues to `mv`."
- REPLACE "`unicode-show` is called with `--`, which it doesn't accept, so that check fails every time." WITH "`unicode-show` always fails because it rejects `--`."
- REPLACE "This script sends a configuration the way the panel's `tcpl_write_torrc()` does:" WITH "This reproduces the panel's `tcpl_write_torrc()` call:"
- REPLACE "Afterwards, as root with that file in place, `tor --verify-config` exits 1 with `Unknown option 'NotATorOption'`." WITH "As root, `tor --verify-config` exits 1 with the invalid file in place."
- REPLACE "I ran this on 16 Dec in a throwaway Whonix-Gateway 18 qube on Qubes OS 4.3.2." WITH "Tested on 16 Dec in a throwaway qube on Qubes OS 4.3.2."
- REPLACE "The qube's template was older than the package, so I installed it with forced dependencies, next to an older helper-scripts (3:52.6-1)." WITH "The older template required a forced install alongside helper-scripts 3:52.6-1."
- REPLACE "The earlier run of the same build on a Whonix-Gateway 18 clone with helper-scripts 3:55.8-1 gives the same results." WITH "The same build gave identical results earlier on a Whonix-Gateway 18 clone with helper-scripts 3:55.8-1."
- REPLACE "I think this is low priority: on Whonix-Gateway, `user` is already in the group `debian-tor` so that it can use Tor's control port" WITH "Low priority: on Whonix-Gateway, `user` already belongs to `debian-tor` for access to Tor's control port"
- REPLACE "#7 proposes a fix: drop the `--`, exit 1 when either check fails before the file is moved into place, and accept only the exact ClientTransportPlugin lines the panel writes." WITH "#7 proposes dropping `--`, exiting 1 before `mv` if either check fails, and accepting only the exact ClientTransportPlugin lines the panel writes."

### Reader

1. The Tor Control Panel's privileged helper writes invalid configurations even when validation fails and reports success. It also warns about malicious Unicode on every save, including valid ASCII configurations.

2. Whonix-Gateway users can save a configuration that Tor refuses to load. They get a misleading Unicode warning even when saving a valid configuration, and the helper's exit status doesn't distinguish success from failure.

3. The linked proposal in #7 removes the unsupported `--` argument, stops before replacing the configuration if either check fails, and accepts only the exact `ClientTransportPlugin` lines the panel generates.

4. Removing `--` lets `unicode-show` run correctly. Exiting before `mv` preserves the previous configuration when validation fails. The reason for restricting plugin lines to exact matches is left to #7.

5. I'd check that both failure paths preserve the previous file, that the panel reports failed saves correctly, and that all supported transport configurations still work. I'd also ask whether the fix was tested with a normally installed package and its supported dependencies. The proof link is still `PROOF_URL`.

6. I would have skimmed these sentences:

   > Tested on 16 Dec in a throwaway qube on Qubes OS 4.3.2.

   > The same build gave identical results earlier on a Whonix-Gateway 18 clone with helper-scripts 3:55.8-1.

   > Written with AI assistance: AI models found the bug, ran the steps above and wrote this text; nobody re-ran the steps by hand.

7. There is no “Testing and verification” section. I'd open “Output of the steps” to check the exit statuses and file contents, particularly because the visible reproduction overwrites the invalid configuration with a valid one before showing a `tor --verify-config` command.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-4-tor-control-panel-6/round-2/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "returns success" WITH "exits 0"

### Reader

1. `tcp-write-torrc` saves a Tor configuration even when validation fails. It reports success to the caller.

2. Users and programs relying on the exit status can mistake an invalid configuration for a valid one.

3. Not stated.

4. Not stated.

5. Does a failed validation leave the previous configuration intact and return a nonzero exit status? Can users still save valid configurations normally?

6. None. I read the entire title.

7. Yes. I'd want to see the saved file and exit status for both valid and invalid configurations. No testing section is visible here.
