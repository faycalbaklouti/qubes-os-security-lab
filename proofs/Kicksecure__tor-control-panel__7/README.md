# Kicksecure/tor-control-panel#7 end-to-end test

I built `tor-control-panel` (`1:8.9-1`) as Debian packages from base `1c65cc0f` and PR head `7d03d493`, installed each into a Qubes `whonix-gateway-18` template clone on Qubes OS 4.3.2, and tested `leaprun tcp-write-torrc` across five configurations (`valid_clean`, `invalid_opt`, `bad_plugin_path`, `short_plugin`, and `bidi_unicode`), plus real `obfs4` bridge bootstrapping and the `tor-control-panel` GUI on dom0 `:0`.

On the base package, `unicode-show --` printed a spurious error even on plain ASCII input, and `tcp-write-torrc` lacked `exit 1` on both `unicode-show` and `tcp-validate-torrc` failures: all four bad inputs (`L5NotATorOption 1`, `ClientTransportPlugin snowflake exec /home/user/l5-evil-plugin --flag`, `ClientTransportPlugin obfs4`, and U+202E bidi Unicode) exited `0` and overwrote `/usr/local/etc/torrc.d/40_tor_control_panel.conf`. With PR #7, `valid_clean` succeeded cleanly (`rc=0`, empty stderr), all four invalid or hostile payloads exited `1` leaving `40_tor_control_panel.conf` untouched (`# sentinel-before`), a valid `obfs4` bridge configuration written via `tcp-write-torrc` bootstrapped Tor to `100% (done)`, and the `tor-control-panel` GUI rendered `Tor is running` with `Bridges type: obfs4`.

## What was tested

PR: [Kicksecure/tor-control-panel#7](https://github.com/Kicksecure/tor-control-panel/pull/7)

| Revision | Commit SHA |
|---|---|
| Base (`master`) | `1c65cc0f0bb1eb783bd1fafe2180692eead2b3d8` |
| PR #7 head | `7d03d4939c58025b560c9d8c13d405c05b858ff0` |

## Environment and versions

| Component | Version / Details |
|---|---|
| Host environment | Nested Qubes OS 4.3.2 lab under QEMU/KVM (`boot_id` `4d6f005e-c18b-4773-b40e-82a531d9513a`, Xen `4.19.6`, dom0 Xorg `:0` `1280x800`) |
| Gateway OS | Whonix-Gateway 18 (Debian 13.5, VM kernel `6.18.64-1.qubes.fc41.x86_64`) |
| `tor` / `obfs4proxy` / `snowflake-client` | `0.4.9.11-1~d13.trixie+1` / `0.0.14-2+b5` / `2.5.1-1+b16` |
| `helper-scripts` / `privleap` / `python3-pyqt6` | `3:55.8-1` / `3:7.2-1` / `6.9.0-2` |
| `tor-control-panel` | `1:8.9-1` `.deb` built from base and PR head |

KSM was enabled on the outer KVM host (`mem-merge=on`) for test capacity and disabled inside dom0. All checks here are functional validation, Tor bootstrap, and GUI checks.

| Build | `.deb` SHA-256 | `tcp-write-torrc` SHA-256 | `tor_control_panel_lib.py` SHA-256 |
|---|---|---|---|
| Base `1c65cc0f` | `40de7f994bd7a573cc009308d3dd797c2e691245c09b2a4aa743ffb29943e1ff` | `632557d20807b20d54ce161dd81031625c81daeca4d4f378a0498b391f59a80f` | `1731b5f7eb746b0fa6779958a775b258c0ee3c3bf9c766a933512ed91bb5d250` |
| PR #7 `7d03d493` | `59b699adf2b87d6fa9143507e5ab8fcc5b554ac8373b5890d463cb0c6e33d399` | `93dbccf32cc06c79d5e742c117940acf05129fee5405e70190ef7ad7bff1dcaf` | `4f0b4254f29335ed6bad292fd5876f672587b6360e16fd99016c5cf2ffb792d1` |

## Results

| `leaprun tcp-write-torrc` input | Base `1c65cc0f` DEB | PR #7 `7d03d493` DEB |
|---|---|---|
| Clean ASCII (`DisableNetwork 0`) | `rc=0`, file written, spurious `unicode-show` error on stderr | `rc=0`, file written, empty stderr (`tor --verify-config` `rc=0`) |
| Invalid option (`L5NotATorOption 1`) | `rc=0`, broken config written (`tor-verify-rc=1`) | `rc=1`, `Unrecognized config command 'L5NotATorOption'!'`, sentinel untouched |
| Untrusted plugin path (`ClientTransportPlugin snowflake exec /home/user/...`) | `rc=0`, arbitrary exec line written and accepted (`validate-rc=0`) | `rc=1`, `Unexpected ClientTransportPlugin line for 'snowflake'!'`, sentinel untouched |
| Short plugin line (`ClientTransportPlugin obfs4`) | `rc=0`, broken line written (`tor-verify-rc=1`) | `rc=1`, `Insufficient arguments for ClientTransportPlugin!`, sentinel untouched |
| Bidi override Unicode (`U+202E` in comment) | `rc=0`, bidi comment written into `40_tor_control_panel.conf` | `rc=1`, `Tor configuration contains potentially malicious Unicode!`, sentinel untouched |
| Packaged `obfs4` bridges + `tor-control-panel` GUI | n/a | `validate-rc=0`, `tor-verify-rc=0`, Tor bootstrapped `100% (done)`, GUI shows `Bridges type: obfs4` |

## Screenshots (full-screen dom0 `:0` captures)

Direct Tor connection (`Bridges type: None`) on PR #7 head:

![Tor Control Panel direct connection on PR #7 head](screens/tcp7-head-1-panel.png)

Packaged `obfs4` bridge connection (`Bridges type: obfs4`, `Tor is running`) after `tcp-write-torrc` regression:

![Tor Control Panel obfs4 bridges connected on PR #7 head](screens/tcp7-head-2-panel-bridges.png)

## What was not covered

- `meek_lite` and `webtunnel` live bridge bootstrapping over the external network were not run; `obfs4` bridges were bootstrapped live to `100%`, and `snowflake`/`obfs4` transport lines were checked in the unit parser tests.

## Files

- [`logs/before-base.log`](logs/before-base.log): all five `leaprun tcp-write-torrc` FIFO cases on base `1c65cc0f` DEB.
- [`logs/after-head.log`](logs/after-head.log): all five `leaprun tcp-write-torrc` FIFO cases on PR #7 `7d03d493` DEB.
- [`logs/regression-gui-and-obfs4.log`](logs/regression-gui-and-obfs4.log): `tor-control-panel` GUI launch and live `obfs4` bridge bootstrap to `100%`.
- [`logs/unit-ci.log`](logs/unit-ci.log): `bash -n` and `tcpl_parse_torrc` unit checks.
- [`screens/tcp7-base-1-panel.png`](screens/tcp7-base-1-panel.png), [`screens/tcp7-head-1-panel.png`](screens/tcp7-head-1-panel.png), [`screens/tcp7-head-2-panel-bridges.png`](screens/tcp7-head-2-panel-bridges.png): full-screen `1280x800` dom0 `:0` PNG screenshots.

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
