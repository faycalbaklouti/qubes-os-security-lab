Form of the text (an edit of our own open issue on QubesOS/qubes-issues, filed with the Minor bug report (Markdown template); kind and priority bug:low):
- Exactly these six headings, in this order, and no others: ### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information.
- Expected and Actual are one line each (Actual may add the decisive lines in a code block).
- Additional information points (workaround, cause permalink, fix PR, proof link, the one limitation); it doesn't narrate. One <details><summary>...</summary> fold at its end with the decisive observed lines given below, verbatim. Full logs stay on the proof page.
- No model names in the body. No @mentions. No lab or host names.
- This is a bug, not a security claim: write no security-grounds paragraph.
- Our fix PR QubesOS/qubes-core-admin#1011 is open and carries the explanation, so the issue stays short and points to it.
- The last line of the body is exactly: Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text; no person re-ran the steps by hand.
- Terms: say "manually set IP" (never "static IP": every qube with a net qube has a fixed address, unman pointed this out in the comments) and "net qube".
- The thread has comments by Qubes maintainers. Follow marmarek's last two comments: two qubes sharing a manually set IP is fine "as long as they are not running at the same time", and qvm-clone copying the IP is expected ("Clone is supposed to make a copy of a qube"). So the problem is the two running at the same time; the clone is only the usual way to get there, not the bug. Quote marmarek's first sentence as the source of Expected, with a link to his comment: https://github.com/QubesOS/qubes-issues/issues/11365#issuecomment-7620971537
- Title (changed: the live one frames the clone as the bug, which marmarek called expected, and says NetVM): A qube started with the IP of a running qube replaces its firewall rules [bug:low]
- Release line: R4.3.2, qubes-core-dom0-4.3.53-1.fc41 in dom0.
- Additional information is plain list items without bold labels.

Facts:
- What the user sees: when a qube starts with the manually set IP of a qube that is already running on the same net qube, the net qube applies the new qube's firewall rules to that address, so the running qube loses its own rules. In the test the first qube had a single drop rule; after its clone (rule accept) started, the first qube's pings left the net qube.
- Why: the net qube's firewall rules in QubesDB are stored per IP address (/qubes-firewall/<ip>/), so the second qube's rules replace the first's.
- Who hits it and when: a user who clones a running qube that has a manually set IP (qvm-clone copies the IP) and starts the clone while the original runs; or any two such qubes started together on one net qube.
- Steps (in dom0):
  1. qvm-create -l red -t fedora-44-xfce --prop netvm=sys-firewall --prop ip=10.137.0.250 work-a
  2. qvm-firewall work-a add action=drop && qvm-firewall work-a del --rule-no 0
  3. qvm-start work-a
  4. qvm-clone work-a work-b && qvm-firewall work-b reset
  5. qvm-start work-b
  6. qubesdb-read -d sys-firewall /qubes-firewall/10.137.0.250/0000
- Expected (observation to expect): the second qube doesn't start while the first runs on the same net qube, and step 6 prints action=drop. Source of the rule: marmarek, 11 Dec 12:50 UTC, link above (not the 13:04 comment, which is about qvm-clone).
- Actual (observed, stock qubes-core-dom0 4.3.53, from the steps alone): both qubes run with 10.137.0.250 and step 6 prints action=accept.
- Extra observation from the test run (not shown by the steps; the run counted packets in the net qube): 3 pings from work-a left the net qube although its only rule is drop. Mention it once, as from my test, with the fold as evidence.
- Cause permalink (rules are written under the qube's IP only): https://github.com/QubesOS/qubes-core-admin/blob/d092db8bd99f77b08eefa6e63e39b3313c26db34/qubes/vm/mix/net.py#L515
- Workaround: don't run both at the same time, or give the clone a different IP before starting it (not tested).
- Affected releases: R4.3, observed with qubes-core-dom0-4.3.53-1.fc41.
- Fix: QubesOS/qubes-core-admin#1011 (open): halted qubes may still share an address, but a qube doesn't start (or connect) while another running qube uses the same address on that net qube. qvm-clone keeps working.
- Proof page (Qubes OS 4.3.2 dom0, 12 Dec 2026, stock and with the PR): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/aaf9a9ed5c59e68d9af139408155b97bbd3bdddb/proofs/QubesOS__qubes-core-admin__1011/README.md
- Decisive lines for the fold (verbatim from logs/before-stock.txt lines 15-38; qube names of the test shown as work-a, work-b and test-firewall):
```
### A work-a: manually set IP 10.137.0.250, single rule drop, running
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    QubesDB in test-firewall /qubes-firewall/10.137.0.250/:
      0000 = action=drop
      policy = drop
    PROBE work-a -> 10.137.0.23: 0 received, echo requests leaving test-firewall: 0

### qvm-clone work-a -> work-b (copies the manually set IP), set work-b firewall to accept
clone rc=0
    work-b ip: 10.137.0.250

### start work-b while work-a is running
start rc=0
work-a|Running|10.137.0.250
work-b|Running|10.137.0.250

### is work-a still firewalled?
    QubesDB in test-firewall /qubes-firewall/10.137.0.250/:
      0000 = action=accept
      policy = drop
    PROBE work-a -> 10.137.0.23: 0 received, echo requests leaving test-firewall: 3
```
  (The pings got no reply because the replies for 10.137.0.250 went to work-b; the count of echo requests leaving the net qube is the observation.)
