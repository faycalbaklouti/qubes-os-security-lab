# qubes-issues#11319: the evidence behind the issue text

A qube keeps the network access of a temporary firewall rule after the rule expires when qubesd restarts before the expiry time. `qvm-firewall` in dom0 then lists only the drop rule, but the firewall qube still applies the expired accept rule. This page shows the log lines behind each claim of [QubesOS/qubes-issues#11319](https://github.com/QubesOS/qubes-issues/issues/11319) and lists the model for each step of that text. The full logs are on the proof page of the fix, [QubesOS/qubes-core-admin#999](https://github.com/QubesOS/qubes-core-admin/pull/999): [proofs/QubesOS__qubes-core-admin__999](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-core-admin__999/README.md).

## What the runs show

The runs of 14 Dec 2026 used bare-metal Qubes OS 4.3.2 with the official `qubes-core-dom0` 4.3.53-1. The qube with the rule is `test-work`. Its firewall qube is `test-fw`, and the pings go to the net qube of `test-fw` at 10.137.0.11.

8 s after expiry, after a qubesd restart 97 s before it, the expired rule is still in the firewall qube and 3 of 3 pings pass ([1-before-stock.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-core-admin__999/logs/live/1-before-stock.txt), case A):

```text
$ qvm-firewall test-work list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
  0000 = action=accept proto=icmp
  0001 = action=drop
  policy = drop
PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
```

A 40 s rule, with qubesd restarted 37 s before its expiry, was still enforced 10 minutes after it expired ([4-stock-10-minutes.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-core-admin__999/logs/live/4-stock-10-minutes.txt)). The checks at 60 s and 300 s gave the same lines.

```text
### 600 s after the rule expired  [2026-12-14T13:50:54Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
```

A named disposable that inherits the rule from its disposable template behaves the same way. In case B of the same log, the rule was kept 8 s after expiry and 3 of 3 pings passed. The proof page of #999 has both cases in its Result table.

## The other claims

- Updating `qubes-core-dom0` restarts qubesd: the package [restarts qubesd](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/rpm_spec/core-dom0.spec.in#L207) when it is updated. The runs restarted qubesd with `systemctl`.
- Cause: only saving the rules starts the expiry timer, not loading them or copying them into a disposable ([qubes/firewall.py](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/firewall.py#L558-L560)).
- Workaround: saving the rules again removes the stale rule. This was shown in an earlier run on Qubes OS 4.3.2 in a virtual machine, with the same `qubes-core-dom0` 4.3.53-1 and a 20 s rule on a qube named `personal` ([trace 11](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/11-live-expiring-firewall-rule-survives-qubesd-restart.txt)). An excerpt, without the empty lines, exit codes and per-packet lines:

```text
# AFTER workaround (re-saving firewall rules triggers QubesDB reload to drop):
$ qvm-firewall personal add drop && qvm-firewall personal del --rule-no 0
$ qvm-run -p -u root sys-firewall 'qubesdb-multiread /qubes-firewall/10.137.0.10/'
0000 = action=drop
policy = drop
$ qvm-run -p personal 'ping -c 2 -W 2 -n 10.0.2.2 || true'
2 packets transmitted, 0 received, +2 errors, 100% packet loss, time 1003ms
```

## Not covered

- A reboot. Going by the code, it has the same effect if the qube starts again before the rule expires.
- Traffic other than ICMP echo.

Models used: finding by Gemini 4 Carbon; first verification and trace 11 by Kimi K3; live runs of 14 Dec (cases A and B, the 10-minute check) by Claude Opus 5.5 and Claude Fable 5.2; review of the first issue text by Claude Opus 5.5; earlier issue texts by Claude Opus 5.5 and Gemini 4 Neon; issue text of 16 Dec by Claude Opus 5.5; plan critique, cuts and reader test of that text and its title by GPT 6.3 Astra; this page by Claude Opus 5.5. The steps up to the earlier issue texts come from our attribution record of the lane transcripts.

Written with AI assistance: the AI ran the tests, wrote this page and checked each quoted line against the linked logs, and no person re-ran the tests by hand.

<!-- models: QubesOS/qubes-issues#11319 -->
## Models used for each step of QubesOS/qubes-issues#11319

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon |
| verification | Kimi K3 (first run and trace 11); Claude Opus 5.5 and Claude Fable 5.2 (14 Dec live runs) |
| review | Claude Opus 5.5 (first issue text) |
| earlier text | Claude Opus 5.5 and Gemini 4 Neon |
| text | Claude Opus 5.5 (prose_writer.py, writer gate; Fable 5.2 access constrained), required-fact restorations and the 16 Dec hold fixes by Claude Opus 5.5 |
| plan critique | GPT 6.3 Astra (round 2) |
| cuts | GPT 6.3 Astra (cut and reader, rounds 1 and 3) |
| proof page | Claude Opus 5.5 |
<!-- /models: QubesOS/qubes-issues#11319 -->
