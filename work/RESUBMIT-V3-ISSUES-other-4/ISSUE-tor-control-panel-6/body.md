The panel's root helper `leaprun tcp-write-torrc` saves configurations Tor refuses to load and exits 0 even when its checks fail. It also prints "ERROR: Tor configuration contains potentially malicious Unicode!" on every call, even for plain ASCII.

The cause is in [tcp-write-torrc, lines 49-56](https://github.com/Kicksecure/tor-control-panel/blob/1c65cc0f0bb1eb783bd1fafe2180692eead2b3d8/usr/libexec/tor-control-panel/tcp-write-torrc#L49-L56): when `unicode-show` or `tcp-validate-torrc` fails, the script prints the error but continues to `mv`. `unicode-show` always fails because it rejects `--`. The validator also accepts any `ClientTransportPlugin ... exec` path; #7 explains that part.

Steps, on Whonix-Gateway 18 with tor-control-panel 1:8.9-1 built from master 1c65cc0f, as `user`. This reproduces the panel's `tcpl_write_torrc()` call:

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

Expected: `NotATorOption 1` is refused (exit 1) and the old file stays; `DisableNetwork 0` is saved without an error.

Actual: both calls print the Unicode error and exit 0, `NotATorOption 1` is written to the file, and `tor --verify-config` then fails with `Unknown option 'NotATorOption'`.

<details><summary>Output of the steps</summary>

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

As root, `tor --verify-config` exits 1 with the invalid file in place.

</details>

Tested on 16 Dec in a throwaway Whonix-Gateway 18 qube on Qubes OS 4.3.2. The older template required a forced install alongside helper-scripts 3:52.6-1. The same build gave identical results earlier on a Whonix-Gateway 18 clone with helper-scripts 3:55.8-1. Full logs, including the earlier run on the base build and the sandbox runs with 10 legitimate configurations: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4a607eff5ad06532bee68aa76329fd3078c63cae/proofs/Kicksecure__tor-control-panel__issue-6-v3/README.md

Low priority: on Whonix-Gateway, `user` already belongs to `debian-tor` for access to Tor's control port ([anon-gw-anonymizer-config postinst](https://github.com/Whonix/anon-gw-anonymizer-config/blob/d498a4a660762a75280c07517a6fec2bdc10dc35/debian/anon-gw-anonymizer-config.postinst#L58-L60)).

#7 proposes dropping `--`, exiting 1 before `mv` if either check fails, and accepting only the exact ClientTransportPlugin lines the panel writes.

Written with AI assistance: AI models found the bug, ran the steps above and wrote this text; nobody re-ran the steps by hand.
