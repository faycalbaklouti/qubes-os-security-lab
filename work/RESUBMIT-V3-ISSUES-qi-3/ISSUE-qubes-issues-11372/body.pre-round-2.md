### Qubes OS release

Qubes OS 4.3.2 (qubes-core-dom0 4.3.53)

### Brief summary

Untrusted code running in a disposable can keep network access the user just revoked through the template's firewall rules. If the user tightens the rules while preloads are waiting, sys-firewall still enforces the old rules for those preloads. I reproduced this on Qubes OS 4.3.2: after I cut default-dvm's firewall to a single `drop` rule, the next two disposables still reached a host outside Qubes. Waiting preloads also keep the template's old tags.

This requires preloaded disposables (`preload-dispvm-max`). R4.3 initial setup preselects them on machines with at least 15 GB of RAM ([setup](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L623), [RAM check](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194)).

### Steps to reproduce

Initially, default-dvm allows everything.

1. `qvm-features dom0 preload-dispvm-max 2`, then wait until `qvm-features default-dvm preload-dispvm` names two disposables.
2. `qvm-firewall default-dvm add drop`
3. `qvm-firewall default-dvm del --rule-no 0` (only `drop` remains)
4. Run this three times, with a host outside Qubes:
   `qvm-run --dispvm=default-dvm -p 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://<host outside Qubes>/'`

### Expected behavior

The template's `drop` rule blocks all three requests (`HTTP=000`).

### Actual behavior

The two preloaded disposables still have `accept` and print `HTTP=200`. The third prints `HTTP=000`.

### Additional information

`is_preload_outdated()` compares a preload with its template but leaves out firewall rules and tags: [dispvm.py#L570-L608](https://github.com/QubesOS/qubes-core-admin/blob/e27c86b604addabc59b89ebac42cfe50f3fe2908/qubes/vm/dispvm.py#L570-L608). QubesOS/qubes-core-admin#1015 compares both and refreshes waiting preloads when either changes on the template.

Workaround: run `qvm-features dom0 preload-dispvm-max 0`, wait until `qvm-features default-dvm preload-dispvm` is empty, then set it back. Restoring it too soon doesn't help.

`main` at e27c86b6 has the same code but was untested.

Proof: [trace of the bug and the workaround](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/09-live-preloaded-disposables-keep-old-firewall.txt), [live run with the fix, including tags](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/746360e143b384d4eac136cd1883124e0c865d82/proofs/QubesOS__qubes-core-admin__1015/README.md)

<details><summary>Decisive trace lines</summary>

```
firewall of disp4710 while it answers:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
disp4710
HTTP=200

firewall of disp4311 while it answers:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
disp4311
HTTP=200

firewall of disp7143 while it answers:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
disp7143
HTTP=000
```

</details>

Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
