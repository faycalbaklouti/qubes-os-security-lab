Title: Preloaded disposables keep stale firewall rules and tags after template changes [sec:mid]

[How to file a helpful issue](https://www.qubes-os.org/doc/issue-tracking/)

### Qubes OS release

Qubes OS 4.3.2 (qubes-core-dom0 4.3.53)

### Brief summary

Code running in a disposable, such as untrusted content opened there, can keep network access that the user has just removed with the disposable template's firewall rules. If the rules are tightened while preloaded disposables are waiting, the preloads keep the old rules, and sys-firewall enforces those. I tested this on Qubes OS 4.3.2. After default-dvm's firewall was cut to a single `drop` rule, the next two disposables still reached a host outside Qubes. Tags behave the same way: a waiting preload keeps the template's old tags.

This only happens when preloaded disposables are on (`preload-dispvm-max`). R4.3 initial setup preselects them on machines with at least 15 GB of RAM ([setup](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L623), [RAM check](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194)).

### Steps to reproduce

At the start, default-dvm allows everything.

1. `qvm-features dom0 preload-dispvm-max 2`, then wait until `qvm-features default-dvm preload-dispvm` names two disposables.
2. `qvm-firewall default-dvm add drop`
3. `qvm-firewall default-dvm del --rule-no 0` (this leaves `drop` as the only rule)
4. Run this three times, with a host outside Qubes:
   `qvm-run --dispvm=default-dvm -p 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://<host outside Qubes>/'`

### Expected behavior

Every request prints `HTTP=000`, because each disposable follows the template's `drop` rule.

### Actual behavior

The first two requests come from the preloaded disposables, which still have `accept`, and they print `HTTP=200`. Only the third prints `HTTP=000`.

### Additional information

`is_preload_outdated()` compares a preload with its template but leaves out firewall rules and tags: [dispvm.py#L570-L608](https://github.com/QubesOS/qubes-core-admin/blob/e27c86b604addabc59b89ebac42cfe50f3fe2908/qubes/vm/dispvm.py#L570-L608). QubesOS/qubes-core-admin#1015 adds both to the comparison. It also refreshes waiting preloads when the template's firewall or tags change.

Workaround: run `qvm-features dom0 preload-dispvm-max 0`, wait until `qvm-features default-dvm preload-dispvm` is empty, then set it back. Setting it back before the old preloads are gone doesn't help.

`main` at e27c86b6 has the same code. I didn't test it there.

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
