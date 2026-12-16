# Facts: QubesOS/qubes-issues#11372 (edit of our open issue, in place)

Title (stays): Preloaded disposables keep stale firewall rules and tags after template changes [sec:mid]
Template: Bug report (Markdown template), six headings exactly.

## Security grounds (open the Brief summary with them)
- Attacker: untrusted content opened in a disposable, that is code running in the disposable qube; it controls that disposable.
- Boundary: the firewall rules the user set on the disposable template, which sys-firewall enforces for the disposable's network access (qube to network).
- Precondition: preloaded disposables are on (`preload-dispvm-max`), and the user tightens the template's firewall rules (or changes its tags) while preloads are waiting. R4.3 initial setup preselects preloaded disposables on machines with at least 15 GB of RAM: https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L623 and https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194
- Shown: on Qubes OS 4.3.2 (qubes-core-dom0 4.3.53, `preload-dispvm-max 2`), after default-dvm's firewall was cut to a single `drop` rule, the next two disposables of default-dvm still reached an HTTP listener outside Qubes (HTTP 200). The third one, started after the change, was blocked (HTTP 000).

## What the user sees
- After tightening a disposable template's firewall rules with `qvm-firewall`, the next disposables handed out still run the old rules, until the preloads made before the change are used up.
- The same holds for tags: with stock 4.3.53, a waiting preload kept the template's old tags after a tag was added to the template (live run in the #1015 proof).
- Who hits it: users with preloaded disposables who change the disposable template's firewall rules or tags.

## Steps (commands as run, default-dvm is the default disposable template and allows everything at the start)
1. `qvm-features dom0 preload-dispvm-max 2`, then wait until `qvm-features default-dvm preload-dispvm` names two disposables.
2. `qvm-firewall default-dvm add drop`
3. `qvm-firewall default-dvm del --rule-no 0` (now the only rule is `drop`)
4. Three times: `qvm-run --dispvm=default-dvm -p 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://<a host outside Qubes>/'` (the run used an HTTP listener on a host outside Qubes)

## Expected / Actual (observations)
- Expected: every request prints `HTTP=000`, because each disposable follows the template's `drop` rule.
- Actual: the first two print `HTTP=200`. They are answered by the two preloaded disposables, whose `qvm-firewall list` still shows `accept`. The third, a newly started disposable, prints `HTTP=000`.

## Cause (one permalink)
- `is_preload_outdated()` compares the private volume size, ephemeral storage, outdated volumes and properties of a preload with its template, but not firewall rules or tags: https://github.com/QubesOS/qubes-core-admin/blob/e27c86b604addabc59b89ebac42cfe50f3fe2908/qubes/vm/dispvm.py#L570-L608

## Workaround (shown in the same run)
- `qvm-features dom0 preload-dispvm-max 0`, wait until `qvm-features default-dvm preload-dispvm` is empty, then set it back. All three requests were then blocked (`HTTP=000`). Setting it back without waiting for the preloads to go away didn't help (first two requests `HTTP=200` again).

## Fix
- Our PR QubesOS/qubes-core-admin#1015 (open) carries the explanation. It compares firewall rules and non-system tags in `is_preload_outdated()` and refreshes waiting preloads when the template's firewall or tags change. With it, in a live Qubes OS 4.3.2 dom0, the waiting preload was replaced by one with the new rules and tag, and its pings were dropped.

## Releases
- Affected: Qubes OS 4.3 (tested on 4.3.2 with qubes-core-dom0 4.3.53). `main` at e27c86b6 has the same code; main itself was not tested (needs a 4.4 dom0).

## Proof
- Before and workaround, full trace: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/09-live-preloaded-disposables-keep-old-firewall.txt
- Live run with the fix, including the tag case: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/746360e143b384d4eac136cd1883124e0c865d82/proofs/QubesOS__qubes-core-admin__1015/README.md

## Decisive trace lines (one fold under Additional information, verbatim from the trace)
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

## Notes for the writer
- Our PR is open and carries the explanation, so the issue stays short and points to it.
- Release line under "Qubes OS release": Qubes OS 4.3.2 (qubes-core-dom0 4.3.53).
- No mentions of people. No lab or host names. No unit-test log (the PR has it).
- Last line, exactly: Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
