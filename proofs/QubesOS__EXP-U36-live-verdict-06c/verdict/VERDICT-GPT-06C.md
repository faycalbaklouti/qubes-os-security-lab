**EXP-U36-06 (c): PRESENT. The missing lines depend on journald's rate limiting.**

With default journald settings, `e2e-u36v-snd2` received all 151 `OK` replies, but none of its 150 lines reached the journal in the paired run. Both single-sender controls stored all 150 lines. With rate limiting switched off, the paired run stored all 150 lines.

| Run | Configuration | S2 OK replies | S2 lines stored |
|---|---|---:|---:|
| C-1 | Alone, default settings | 151 | 150/150 |
| C-2 | Paired, default settings | 151 | 0/150 |
| C-3 | Alone, default settings | 151 | 150/150 |
| C-4 | Paired, rate limiting off | 151 | 150/150 |

**Recorded evidence**

C-1 — `proof-raw/06-C-u36c.log`:

```text
== C-1: control, the second sender alone, default journald settings
OK replies: e2e-u36v-snd2=151 for 150 lines
S1 lines in the journal: 0
S2 lines in the journal: 150
```

C-2 — `proof-raw/06-C-u36c.log`:

```text
== C-2: 06 (c), both senders, default journald settings
OK replies: e2e-u36v-snd1=200001 for 200000 lines, e2e-u36v-snd2=151 for 150 lines
S1 lines in the journal: 35000
S2 lines in the journal: 0
```

C-3 — `proof-raw/06-C-u36c.log`:

```text
== C-3: control again, the second sender alone, default journald settings
OK replies: e2e-u36v-snd2=151 for 150 lines
S1 lines in the journal: 0
S2 lines in the journal: 150
```

C-4 — `proof-raw/06-C-u36c.log`:

```text
== C-4: journald rate limiting switched off in the receiver
RateLimitIntervalSec=0
RateLimitBurst=0
OK replies: e2e-u36v-snd1=200001 for 200000 lines, e2e-u36v-snd2=151 for 150 lines
S1 lines in the journal: 200000
S2 lines in the journal: 150
```

**Suppressed messages**

`proof-raw/06-C-u36c.log` records the following line during C-3 and again in the query covering the period since the start of C-2:

```text
2026-12-17T22:21:27+00:00 e2e-u36v-logvm systemd-journald[231]: Suppressed 165150 messages from session-2.scope
```

Both occurrences report the same event. Its count exactly matches the missing lines in C-2: 165,000 from S1 plus 150 from S2. The immediate C-2 query showed no suppression line, and neither did C-1 or C-4.

**Unit fields of both senders**

C-2 — `proof-raw/06-C-u36c.log`:

```text
unit fields of one entry per sender:
    _UID=1000
    _SYSTEMD_OWNER_UID=1000
    _SYSTEMD_SLICE=user-1000.slice
    _SYSTEMD_SESSION=2
    _SYSTEMD_UNIT=session-2.scope
(no entry from e2e-u36v-snd2 to inspect)
```

C-4 — `proof-raw/06-C-u36c.log`, with entries available for both senders:

```text
unit fields of one entry per sender:
    _UID=1000
    _SYSTEMD_SESSION=2
    _SYSTEMD_OWNER_UID=1000
    _SYSTEMD_UNIT=session-2.scope
    _SYSTEMD_SLICE=user-1000.slice
    _UID=1000
    _SYSTEMD_SESSION=2
    _SYSTEMD_OWNER_UID=1000
    _SYSTEMD_UNIT=session-2.scope
    _SYSTEMD_SLICE=user-1000.slice
```

Both senders have identical recorded unit fields, including `_SYSTEMD_UNIT=session-2.scope`, which matches the unit named in the suppression message.
