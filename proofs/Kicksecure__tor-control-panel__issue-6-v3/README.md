# tcp-write-torrc saves Tor configurations that fail validation and returns success

Evidence for [Kicksecure/tor-control-panel#6](https://github.com/Kicksecure/tor-control-panel/issues/6). The proposed fix and its test on Qubes-Whonix 18 are in [Kicksecure/tor-control-panel#7](https://github.com/Kicksecure/tor-control-panel/pull/7).

## Run of 16 Dec 2026 ([`live-16dec.log`](live-16dec.log))

Where it ran: a throwaway Whonix-Gateway 18 qube on Qubes OS 4.3.2, with no net qube, with `tor-control-panel` 1:8.9-1 built as a Debian package from master `1c65cc0f` (`.deb` SHA-256 `40de7f994bd7a573cc009308d3dd797c2e691245c09b2a4aa743ffb29943e1ff`; installed `tcp-write-torrc` SHA-256 `632557d20807b20d54ce161dd81031625c81daeca4d4f378a0498b391f59a80f`) and `privleap` 3:7.2-1 built from master `f78dcfdd`.

The qube's template was older than these packages, so the log records three changes made to the test qube to install them: `dpkg --force-depends --force-breaks` (the template has no `python3-pyqt6`, which only the panel's GUI uses, and an older `anon-connection-wizard`), and the old `anon-connection-wizard` privleap file was moved aside because it defines the action `tor-config-sane` a second time. `helper-scripts` in the qube is 3:52.6-1, older than on a current gateway; `tcp-write-torrc` and `tcp-validate-torrc` themselves are the master build. The earlier run below used `helper-scripts` 3:55.8-1 and shows the same results: every case exits 0, and the Unicode error appears for a clean configuration too.

As `user` (member of `debian-tor`), this script sends a configuration the way the panel's `tcpl_write_torrc()` does: start `leaprun tcp-write-torrc`, wait until the FIFO is writable, write the configuration, then wait for leaprun's exit code:

```sh
fifo=/run/tor-control-panel/tcp-write-torrc.fifo
conf=/usr/local/etc/torrc.d/40_tor_control_panel.conf
send() {
  leaprun tcp-write-torrc & pid=$!
  until [ -p "$fifo" ] && [ -w "$fifo" ]; do
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  printf '%s\n' "$1" > "$fifo"
  wait "$pid"; echo "exit $?"
  cat "$conf"
}
send 'NotATorOption 1'
send 'DisableNetwork 0'
```

| Input | tcp-write-torrc output | Exit | `40_tor_control_panel.conf` afterwards |
|---|---|---|---|
| `NotATorOption 1` | `ERROR: Tor configuration contains potentially malicious Unicode!` and `ERROR: Could not parse torrc: 'Unrecognized config command 'NotATorOption'!'` | 0 | `NotATorOption 1` |
| `DisableNetwork 0` | `ERROR: Tor configuration contains potentially malicious Unicode!` | 0 | `DisableNetwork 0` |

Then, as root, with `NotATorOption 1` in that file: `tor --verify-config` fails with `Unknown option 'NotATorOption'` (exit 1).

## Earlier runs

- [`pr7-before-base.log`](pr7-before-base.log): the same base build on a Whonix-Gateway 18 clone (13 Dec), with `helper-scripts` 3:55.8-1, sent through `leaprun tcp-write-torrc` by a Python client. Every case returns 0, including `ClientTransportPlugin snowflake exec /home/user/l5-evil-plugin --flag`, which `tcp-validate-torrc` also accepts (`validate-rc=0`). Copied byte for byte from `proofs/Kicksecure__tor-control-panel__7/logs/before-base.log`.
- [`sandbox-runs.log`](sandbox-runs.log): the real `tcp-write-torrc` in a sandbox, not a Whonix-Gateway (12 Dec), with 10 legitimate configurations (plain, network disabled, obfs4, snowflake, meek_lite, mixed bridges, HTTPS proxy with authentication, SOCKS4, SOCKS5 with authentication, obfs4 with SOCKS5) and hostile ones. The section `upstream` is master. Copied byte for byte from `proofs/Kicksecure__tor-control-panel__issue-6/tor-control-panel.log`.

## Why `user` can reach Tor's control port

On Whonix-Gateway, the `anon-gw-anonymizer-config` package adds `user` to the group `debian-tor` "so account user can access Tor's control port" ([postinst](https://github.com/Whonix/anon-gw-anonymizer-config/blob/d498a4a660762a75280c07517a6fec2bdc10dc35/debian/anon-gw-anonymizer-config.postinst#L58-L60)). The log above shows `user` in that group.

<!-- models: Kicksecure/tor-control-panel#6 -->
## Models used for each step of Kicksecure/tor-control-panel#6

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (attribution.json) |
| verification | Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon (attribution.json); 16 Dec live re-run of the steps in the body, as user in a throwaway Whonix-Gateway 18 qube with the master build, by Claude Opus 5.5 (this lane) |
| review | review: earlier pre-posting review unknown (attribution.json); this rework: plan and prose critique by GPT 6.3 Astra (council.py), rounds 1-2 |
| text | original body: Gemini 4 Neon, edited by Claude Opus 5.5 (attribution.json); this rewrite: Claude Fable 5.1 (prose_writer.py, clean context; writer gate, Fable 5.2 access constrained) with factual and restoration edits by Claude Opus 5.5 (this lane), cut-only critique by GPT 6.3 Astra; proof README by Claude Opus 5.5 |
| kind judgement | unknown for the original tag (no record in attribution.json); [bug:low] kept unchanged in this rework by Claude Opus 5.5, not re-judged; the held SEC-KIND-SWEEP-20261214 proposal of [sec:low] was not confirmed and stays held |
<!-- /models: Kicksecure/tor-control-panel#6 -->
