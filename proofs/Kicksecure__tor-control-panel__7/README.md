# tor-control-panel#7: the torrc helper wrote configs that failed its own checks, and the head refused them

The Tor config helper didn't stop after a failed check. It wrote all five test configs and returned success, including four invalid or hostile ones. It also printed a false Unicode error for plain ASCII input. The PR head refused all four bad configs without changing the file and wrote the valid config without the false error.

Packages were built from the base and from the head, and installed in a clone of the Qubes `whonix-gateway-18` template on Qubes OS 4.3.2, running nested under KVM. The full output is in [`logs/before-base.log`](logs/before-base.log) and [`logs/after-head.log`](logs/after-head.log).

Pull request: [Kicksecure/tor-control-panel#7](https://github.com/Kicksecure/tor-control-panel/pull/7), closed without merging on 16 December 2026. The audit's account closed it because [org-ai-assisted/tor-control-panel#18](https://github.com/org-ai-assisted/tor-control-panel/pull/18) was opened first and fixes the same three bugs. The issue, [Kicksecure/tor-control-panel#6](https://github.com/Kicksecure/tor-control-panel/issues/6), was closed as not planned the same day, for the same reason.

## Result

The test ran `leaprun tcp-write-torrc` on five inputs. Before each case the file `/usr/local/etc/torrc.d/40_tor_control_panel.conf` held only `# sentinel-before`.

| Input | Base `1c65cc0f` | Head `7d03d493` |
|---|---|---|
| Clean ASCII | written, false Unicode error | written |
| Unknown option | written, Tor rejects it | refused |
| Plugin from the home folder | written, accepted | refused |
| Short plugin line | written, Tor rejects it | refused |
| Bidi Unicode | written | refused |
| Normal use: obfs4 bridges | not run | written, Tor at 100% |

On the base every input exited with `rc=0`. With the head the refused inputs exited with `rc=1`, and the file stayed untouched.

- Clean ASCII, the case `valid_clean`, is `DisableNetwork 0`. On the base, stderr had a false `unicode-show` error. The head exited with `rc=0` too, stderr was empty, and `tor --verify-config` gave `rc=0`.
- The unknown option, `invalid_opt`, is `L5NotATorOption 1`. The base wrote a broken config (`tor-verify-rc=1`). The head printed `Unrecognized config command 'L5NotATorOption'!'`.
- The plugin from the home folder, `bad_plugin_path`, is `ClientTransportPlugin snowflake exec /home/user/l5-evil-plugin --flag`. The base wrote and accepted the exec line (`validate-rc=0`). The head printed `Unexpected ClientTransportPlugin line for 'snowflake'!'`.
- The short plugin line, `short_plugin`, is `ClientTransportPlugin obfs4`. The base wrote a broken line (`tor-verify-rc=1`). The head printed `Insufficient arguments for ClientTransportPlugin!`.
- The bidi Unicode case, `bidi_unicode`, has `U+202E` in a comment. The base wrote the bidi comment into `40_tor_control_panel.conf`. The head printed `Tor configuration contains potentially malicious Unicode!`.

On the base, `unicode-show --` printed a false error even for plain ASCII. `tcp-write-torrc` lacked an `exit 1` after a failed check of `unicode-show` or `tcp-validate-torrc`. The plugin case on the base, from [`logs/before-base.log`](logs/before-base.log):

```text
CASE=bad_plugin_path leaprun_rc=0
  stdout: "mode of '/usr/local/etc/torrc.d/40_tor_control_panel.conf' retained as 0644 (rw-r--r--)"
  stderr: '/usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Tor configuration contains potentially malicious Unicode!'
[...]
40_tor_control_panel.conf after:
ClientTransportPlugin obfs4 exec /usr/bin/obfs4proxy$
ClientTransportPlugin snowflake exec /home/user/l5-evil-plugin --flag$
UseBridges 1$
Bridge obfs4 192.0.2.1:443 0123456789ABCDEF0123456789ABCDEF01234567 cert=AAAA iat-mode=0$
validate-rc=0
tor-verify-rc=0
```

The invalid option with the head, from [`logs/after-head.log`](logs/after-head.log):

```text
CASE=invalid_opt leaprun_rc=1
  stdout: ''
  stderr: "/usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Could not parse torrc: 'Unrecognized config command 'L5NotATorOption'!'"
[...]
40_tor_control_panel.conf after:
# sentinel-before$
validate-rc=0
tor-verify-rc=0
```

### The obfs4 run with the head

The last row ran on the head only ([`logs/regression-gui-and-obfs4.log`](logs/regression-gui-and-obfs4.log)). In the test script, the call of `tcp-write-torrc` for the bridge config timed out after 20 seconds (`rc=1`), but the file held the bridge config. Root then ran `tcp-validate-torrc` and `tor --verify-config` on it outside the script, and both passed. Root restarted `tor@default`, and Tor bootstrapped to `100% (done)`. The GUI then showed `Tor is running` with `Bridges type: obfs4`.

## Screenshots

These are full-screen captures of dom0 `:0`, with the head installed.

Direct Tor connection (`Bridges type: None`):

![Tor Control Panel direct connection on PR #7 head](screens/tcp7-head-1-panel.png)

The packaged obfs4 bridges, after Tor bootstrapped with them:

![Tor Control Panel obfs4 bridges connected on PR #7 head](screens/tcp7-head-2-panel-bridges.png)

## What was tested

- Base (`master`): `1c65cc0f0bb1eb783bd1fafe2180692eead2b3d8`
- PR #7 head: `7d03d4939c58025b560c9d8c13d405c05b858ff0`

Version `1:8.9-1` of tor-control-panel was built as a Debian package from each revision. The SHA-256 values:

- Base `1c65cc0f` DEB: `40de7f994bd7a573cc009308d3dd797c2e691245c09b2a4aa743ffb29943e1ff`
- Base `tcp-write-torrc`: `632557d20807b20d54ce161dd81031625c81daeca4d4f378a0498b391f59a80f`
- Base `tor_control_panel_lib.py`: `1731b5f7eb746b0fa6779958a775b258c0ee3c3bf9c766a933512ed91bb5d250`
- PR #7 `7d03d493` DEB: `59b699adf2b87d6fa9143507e5ab8fcc5b554ac8373b5890d463cb0c6e33d399`
- PR #7 `tcp-write-torrc`: `93dbccf32cc06c79d5e742c117940acf05129fee5405e70190ef7ad7bff1dcaf`
- PR #7 `tor_control_panel_lib.py`: `4f0b4254f29335ed6bad292fd5876f672587b6360e16fd99016c5cf2ffb792d1`

## Environment

| Component | Version |
|---|---|
| Host | Qubes OS 4.3.2 nested under QEMU/KVM, Xen `4.19.6`, dom0 Xorg `:0` at `1280x800` |
| Gateway | Whonix-Gateway 18 (Debian 13.5), qube kernel `6.18.64-1.qubes.fc41.x86_64` |
| `tor` / `obfs4proxy` / `snowflake-client` | `0.4.9.11-1~d13.trixie+1` / `0.0.14-2+b5` / `2.5.1-1+b16` |
| `helper-scripts` / `privleap` / `python3-pyqt6` | `3:55.8-1` / `3:7.2-1` / `6.9.0-2` |
| `tor-control-panel` | `1:8.9-1` `.deb`, built from the base and from the head |

The dom0 `boot_id` was `4d6f005e-c18b-4773-b40e-82a531d9513a`. KSM was on in the outer KVM host (`mem-merge=on`) for test capacity and off inside dom0. All checks here are functional checks of validation, Tor bootstrap and the GUI, and none is a timing or memory measurement.

## Not covered

- Live bootstrapping over `meek_lite` and `webtunnel` bridges on the external network. Only obfs4 bridges were bootstrapped live, to 100%. The snowflake and obfs4 transport lines were checked in the unit tests of the parser `tcpl_parse_torrc` ([`logs/unit-ci.log`](logs/unit-ci.log)).
- The obfs4 run on the base package.
- A bridge config written by the helper within the time limit. In the obfs4 run the call timed out, and root checked the file and restarted Tor by hand.

## Files

- [`logs/before-base.log`](logs/before-base.log): the five cases on the base.
- [`logs/after-head.log`](logs/after-head.log): the same with the head.
- [`logs/regression-gui-and-obfs4.log`](logs/regression-gui-and-obfs4.log): the GUI launch and the live obfs4 bootstrap to `100%`.
- [`logs/unit-ci.log`](logs/unit-ci.log): `bash -n` and the parser unit checks.
- [`screens/`](screens/): the two screenshots above, and [the panel with the base package](screens/tcp7-base-1-panel.png).
- [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces in folded blocks, and the summary written for the pull request.

<!-- models: Kicksecure/tor-control-panel#7 and Kicksecure/tor-control-panel#6 -->
## Models used for each step of Kicksecure/tor-control-panel#7 and Kicksecure/tor-control-panel#6

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (RESUBMIT-ATTRIB/attribution.json item 163) |
| verification | original: Gemini 4 Carbon (L5b), Claude Fable 5.2 and Gemini 4 Carbon (advisory 51 review); duplicate check against org-ai-assisted/tor-control-panel#18: Claude Opus 5.5 (this lane) |
| code | none ships; the withdrawn patch 7d03d493 was written by Claude Opus 5.5 (6 of 9 added lines), the other 3 lines unattributed, committed in a Gemini 4 Neon session (RESUBMIT-ATTRIB item 163) |
| review | reply round 1 of comment-7.md: GPT 6.3 Astra, reply round 1 of comment-6.md: GPT 6.3 Astra |
| text | Claude Opus 5.5 (prose_writer.py, both comments; fact sheet and disclosure lines by Claude Opus 5.5 in this lane) |
| kind judgement | unchanged [bug:low] (Claude Opus 5.5, SEC-KIND-XFAM); no re-judge for a withdrawal |
<!-- /models: Kicksecure/tor-control-panel#7 and Kicksecure/tor-control-panel#6 -->

<!-- models: Kicksecure/tor-control-panel#6 -->
## Models used for each step of Kicksecure/tor-control-panel#6

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (RESUBMIT-ATTRIB/attribution.json item 163) |
| verification | original: Gemini 4 Carbon (L5b), Claude Fable 5.2 and Gemini 4 Carbon (advisory 51 review); duplicate check against org-ai-assisted/tor-control-panel#18: Claude Opus 5.5 (this lane) |
| code | none ships; the withdrawn patch 7d03d493 was written by Claude Opus 5.5 (6 of 9 added lines), the other 3 lines unattributed, committed in a Gemini 4 Neon session (RESUBMIT-ATTRIB item 163) |
| review | reply round 1 of comment-7.md: GPT 6.3 Astra, reply round 1 of comment-6.md: GPT 6.3 Astra |
| text | Claude Opus 5.5 (prose_writer.py, both comments; fact sheet and disclosure lines by Claude Opus 5.5 in this lane) |
| kind judgement | unchanged [bug:low] (Claude Opus 5.5, SEC-KIND-XFAM); no re-judge for a withdrawal |
<!-- /models: Kicksecure/tor-control-panel#6 -->

<!-- models: Kicksecure/tor-control-panel#7 -->
## Models used for each step of Kicksecure/tor-control-panel#7

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (RESUBMIT-ATTRIB/attribution.json item 163) |
| verification | original: Gemini 4 Carbon (L5b), Claude Fable 5.2 and Gemini 4 Carbon (advisory 51 review); duplicate check against org-ai-assisted/tor-control-panel#18: Claude Opus 5.5 (this lane) |
| code | none ships; the withdrawn patch 7d03d493 was written by Claude Opus 5.5 (6 of 9 added lines), the other 3 lines unattributed, committed in a Gemini 4 Neon session (RESUBMIT-ATTRIB item 163) |
| review | reply round 1 of comment-7.md: GPT 6.3 Astra, reply round 1 of comment-6.md: GPT 6.3 Astra |
| text | Claude Opus 5.5 (prose_writer.py, both comments; fact sheet and disclosure lines by Claude Opus 5.5 in this lane) |
| kind judgement | unchanged [bug:low] (Claude Opus 5.5, SEC-KIND-XFAM); no re-judge for a withdrawal |
<!-- /models: Kicksecure/tor-control-panel#7 -->

Models used: tests by Gemini 4 Carbon, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
