# FACTS for Kicksecure/tor-control-panel#6 (rewrite of our own issue body)

New title: tcp-write-torrc saves Tor configurations that fail validation and returns success [bug:low]

- Symptom: `leaprun tcp-write-torrc`, which the panel uses to save its Tor configuration as root, writes the new configuration to /usr/local/etc/torrc.d/40_tor_control_panel.conf and exits 0 even when its own checks fail. A configuration that Tor then refuses to load gets saved.
- Second symptom: it also prints "ERROR: Tor configuration contains potentially malicious Unicode!" for a plain ASCII configuration, on every call.
- Third point, one sentence only: the validator also accepts any `ClientTransportPlugin ... exec` path (shown in the earlier run on the proof page). #7 explains it.
- Cause: when `unicode-show` or `tcp-validate-torrc` fails, the script prints the error but doesn't exit, so `mv` puts the file in place. `unicode-show` is called with `--`, which it doesn't accept, so that check fails every time. Cause permalink: https://github.com/Kicksecure/tor-control-panel/blob/1c65cc0f0bb1eb783bd1fafe2180692eead2b3d8/usr/libexec/tor-control-panel/tcp-write-torrc#L49-L56
- Steps (Whonix-Gateway 18 with tor-control-panel 1:8.9-1 from master 1c65cc0f, as `user`): this script sends a configuration the way the panel's `tcpl_write_torrc()` does. Quote it exactly:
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
- Expected: `NotATorOption 1` is refused (exit 1) and the old file stays; `DisableNetwork 0` is saved without an error.
- Actual (observed exactly with these steps, 16 Dec, in a throwaway Whonix-Gateway 18 qube on Qubes OS 4.3.2 with the master build installed), verbatim output for the fold:
```
/usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Tor configuration contains potentially malicious Unicode!
/usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Could not parse torrc: 'Unrecognized config command 'NotATorOption'!'
mode of '/usr/local/etc/torrc.d/40_tor_control_panel.conf' retained as 0644 (rw-r--r--)
exit 0
NotATorOption 1
/usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Tor configuration contains potentially malicious Unicode!
mode of '/usr/local/etc/torrc.d/40_tor_control_panel.conf' retained as 0644 (rw-r--r--)
exit 0
DisableNetwork 0
```
  and afterwards, as root, with that file in place: `tor --verify-config` fails with `Unknown option 'NotATorOption'` (exit 1).
- Test-environment caveat, one short sentence at most (it's on the proof page): the qube's template was older than the package, so the package was installed with forced dependencies; nothing that tcp-write-torrc uses was changed.
- Why low priority: on Whonix-Gateway, `user` is in the group `debian-tor` so that it can use Tor's control port (anon-gw-anonymizer-config's postinst: https://github.com/Whonix/anon-gw-anonymizer-config/blob/d498a4a660762a75280c07517a6fec2bdc10dc35/debian/anon-gw-anonymizer-config.postinst#L58-L60). Keep this one sentence; #7 refers to #6 for it ("see #6"). Don't claim what a plugin could do.
- Proposed fix: #7 (open), which drops the `--`, exits 1 when either check fails before the file is moved into place, and accepts only the exact ClientTransportPlugin lines the panel writes. Say "#7 proposes a fix: ..." in one sentence.
- Full logs (this run, the earlier run on the base build, and the sandbox runs with 10 legitimate configurations that #7 also refers to): PROOF_URL
- Affected: master 1c65cc0f (1:8.9-1).
- Disclosure facts: AI models found the bug, ran the tests and wrote this text; nobody re-ran the steps by hand.

Format rules for this text:
- Kicksecure has no issue template: plain paragraphs, no headings. Steps as a short numbered list or one code block. Expected and Actual one line each.
- Exactly one plain <details><summary>...</summary> fold (non-bold summary) with the decisive lines below; no "Testing and verification" spoiler (that is for PRs).
- The proof link is written literally as PROOF_URL (the publisher replaces it). Use it once, e.g. "Full logs: PROOF_URL".
- No security claim of any kind (this is a bug, tagged [bug:low]).
- Last line, exactly one sentence: Written with AI assistance: <what the AI did and what was checked by hand>.
- Name the issue's pull request as "#N" (same repository).
