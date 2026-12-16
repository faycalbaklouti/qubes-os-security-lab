# Facts: QubesOS/qubes-issues#11395 (in-place edit of our open issue)

Kind and priority: bug:low. Template: Minor bug report, the six headings exactly.
Title (new): Qube Settings grants a new "Allow full access" period on OK after Apply [bug:low]
Qubes OS release line: Qubes OS 4.3.2 (qubes-manager 4.3.25-1)

- What the user sees: in Qube Settings, after ticking "Allow full access for N min" and clicking Apply, clicking OK in the same window saves the firewall again and starts a new N-minute period from that click, even when the first period has already ended. So full access comes back after the time the user set.
- Only OK was tested after the period ended; do not claim a second Apply. It takes the user's own click; nothing in a qube can trigger it. No security-grounds paragraph.
- Steps (in dom0, run as written on bare-metal Qubes OS 4.3.2 with the shipped qubes-manager 4.3.25-1, with real pointer clicks):
  1. Use a running qube with a net qube (`work-test` below). In its Firewall rules tab, select "Limit outgoing connections to ...".
  2. Run `qubes-vm-settings --tab firewall work-test`. Tick "Allow full access for", set 1 min and click Apply.
  3. Run `qvm-firewall work-test list`: it shows an `accept` row with `+55s` in the EXPIRE column.
  4. Leave the window open for more than a minute. `qvm-firewall work-test list` no longer shows that row.
  5. Click OK and run `qvm-firewall work-test list` again.
- Expected: no new rule after OK, because nothing changed since Apply.
- Actual (observed): a new `accept` row with `+53s` in EXPIRE. The net qube applied it: the qube's chain in `nft list table ip qubes-firewall` had a plain `accept` again. (Traffic wasn't tested; the effect is the rule seen in the net qube.)
- Cause: after the first save the firewall model keeps its changed flag, and Apply doesn't reload the Firewall rules tab, so OK writes all rules again with a new expiry counted from now: https://github.com/QubesOS/qubes-manager/blob/55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b/qubesmanager/firewall.py#L396-L418 and https://github.com/QubesOS/qubes-manager/blob/55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b/qubesmanager/settings.py#L377-L391 . The same code is on main 55a87fe; only the shipped package was run.
- Related but different: QubesOS/qubes-issues#11319 (expire rules that stay active in the net qube after a qubesd restart). Unlike #11319, the first rule here expires normally; OK saves a new one.
- Video of the whole screen (Apply, the wait shown 10x faster, then OK; the pointer, clicks and keys are drawn from the run's own log). The URL must stand alone in its own paragraph to play:
  https://github.com/user-attachments/assets/e475a0ac-d343-41ad-8ef2-2ae3ddd23c7c
- No PR, and don't offer one. Workaround: none tested.
- Proof page (logs, screenshots, video): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fd0959715f83237f18e7fee24bd16f20c56a1c2c/proofs/QubesOS__qubes-manager__fw-apply-ok/README.md
- The one fold, verbatim lines from raw/run2-issue.log (keep exactly):
  11:07:49 == step 3: wait 75 s with the window open
  $ date -u +%T
  11:09:01
  $ qvm-firewall work-test list
  NO  ACTION  HOST           PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
  0   accept  192.0.2.10/32  -         -        -               -          -       -
  1   accept  -              -         -        dns             -          -       -
  2   accept  -              icmp      -        -               -          -       -
  3   drop    -              -         -        -               -          -       -
  11:09:02 == step 4: click OK
  $ date -u +%T
  11:09:08
  $ qvm-firewall work-test list
  NO  ACTION  HOST           PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
  0   accept  192.0.2.10/32  -         -        -               -          -       -
  1   accept  -              -         -        -               -          +53s    -
  2   accept  -              -         -        dns             -          -       -
  3   accept  -              icmp      -        -               -          -       -
  4   drop    -              -         -        -               -          -       -
- Disclosure sentence (exact, last line): Written with AI assistance: AI models found the bug, ran the test in dom0 on bare-metal Qubes OS 4.3.2 and wrote this report, with nothing checked by hand.
