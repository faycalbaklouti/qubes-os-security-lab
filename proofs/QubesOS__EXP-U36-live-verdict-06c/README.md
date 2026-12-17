# Item 06 (c) rerun on the R4.4 development build: present, and it depends on journald's rate limiting

While one qube floods the `qubes.Log` receiver, journald drops every line of a second, slower sender, although that sender gets an `OK` reply for each line. Both qubes' lines reach journald under one unit, `session-2.scope`, and journald applies its rate limit per unit. With rate limiting switched off in the receiving qube, all lines are stored.

This rerun completes part (c) of item 06 on the [proof page of the six behaviour checks](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/proofs/QubesOS__EXP-U36-live-verdict/README.md#item-06), where the first R4.4 run gave no verdict. Its single-sender control stored 0 of 150 lines, which the plan's rule doesn't allow. That control started 19 seconds after the flood, and journald's default rate-limit interval is 30 seconds. This rerun waits 40 seconds without traffic before each run and checks the control both before and after the flood.

| Run | Second sender, lines stored | journald | First sender, lines stored | Second sender, `OK` replies |
|---|---|---|---|---|
| C-1, alone | 150 of 150 | default | none sent | 151 |
| C-2, both | 0 of 150 | default | 35,000 of 200,000 | 151 |
| C-3, alone | 150 of 150 | default | none sent | 151 |
| C-4, both | 150 of 150 | rate limiting off | 200,000 of 200,000 | 151 |

In the runs marked alone, only the second sender sent.

A second AI model applied the plan's rule to the recorded output alone. Its answer in [`verdict/VERDICT-GPT-06C.md`](verdict/VERDICT-GPT-06C.md) is "PRESENT. The missing lines depend on journald's rate limiting."

## What the log shows

From [`proof-raw/06-C-u36c.log`](proof-raw/06-C-u36c.log), the paired run with the default settings:

```text
OK replies: sender-1=200001 for 200000 lines, sender-2=151 for 150 lines
S1 lines in the journal: 35000
S2 lines in the journal: 0
```

journald reported the drop when the next control run started:

```text
2026-12-17T22:21:27+00:00 log-receiver systemd-journald[231]: Suppressed 165150 messages from session-2.scope
```

That count is the 165,000 missing first-sender lines plus the 150 second-sender lines. In the run with rate limiting off, one entry per sender shows the same unit fields, `_SYSTEMD_UNIT=session-2.scope` and `_SYSTEMD_SESSION=2` included.

## How it ran

The step [`proof-raw/06-C.sh`](proof-raw/06-C.sh) reuses the plan's helpers in [`proof-raw/bin/`](proof-raw/bin/) unchanged. It keeps the plan's sender scripts, line counts and timing. The first sender sends 200,000 lines as fast as it can. Four seconds later the second sender starts sending 150 numbered lines, one every 0.05 seconds. Every counted run uses the receiving qube's default journald settings, as the rule asks. Only C-4 adds a drop-in in `/run` that switches rate limiting off, and the step removes it afterwards. The receiver's journald configuration sets nothing outside comments.

The test qubes are a receiver and two senders on `fedora-44-xfce`, with a policy file that allows `qubes.Log` from the two senders only. The step removed the policy file and the three qubes at the end. [`proof-raw/cleanup-C-u36c.log`](proof-raw/cleanup-C-u36c.log) shows no test qube or policy file left and the same `rpm -V` line as at the start.

| | |
|---|---|
| Build | Qubes release 4.4.1 (Rdevel), installed from the signed ISO Qubes-devel.202612061907 and updated |
| Versions | the same as the first R4.4 run: qubes-core-dom0 4.4.1-1.99.fc41, qubes-core-qrexec-dom0 4.4.2-1.23.fc41, xen-hypervisor 4.22.0-1.18.fc41, kernel 6.18.68-1.qubes.34.fc41; in the receiver qubes-core-agent 4.4.2-1.42.fc44 and systemd 259.10 ([`proof-raw/V-C-u36c.log`](proof-raw/V-C-u36c.log)) |
| Machine | a throwaway copy of another lane's stopped R4.4 test disk in a nested virtual machine with 8 vCPUs and 16 GiB, on the same virtualization host and boot as the first R4.4 run |
| KSM | off in dom0 (`dom0_ksm_run=0` in every log header) and on the virtualization host (`ksm_run=0` before and after, [`proof-raw/host/`](proof-raw/host/)); QEMU ran with `mem-merge=off` (`proof-raw/host/qemu-machine.txt`) |
| Run | 17 December 2026, 22:17:04Z to 22:22:44Z; dom0 boot_id de060b30-a525-4d8e-9639-e53b8917cf77 |

That disk has no Whonix qubes and four halted qubes from the other lane. Item 06 uses neither.

## Qube names

The excerpts name the throwaway qubes by role. In the raw logs each name starts with the prefix of the test qubes, followed by this suffix:

| Role | Suffix in the raw logs |
|---|---|
| `log-receiver` | `logvm` |
| `sender-1` | `snd1` |
| `sender-2` | `snd2` |

## The verdict session

The judging model answered once, in a separate session with no other model to fall back on and file reading as its only tool. Its input [`verdict/gpt-input-06C.md`](verdict/gpt-input-06C.md) holds the plan's behaviour text, question and rule for part (c) as written. It adds one paragraph of recorded facts, the log and the step script, and [`verdict/build_input.py`](verdict/build_input.py) built it. The exact command is in [`verdict/command.txt`](verdict/command.txt). The record in [`verdict/VERDICT-GPT-06C.models`](verdict/VERDICT-GPT-06C.models) shows two answers from that one model and one read of its input. The event stream is in [`verdict/gpt-transcript-06C.jsonl`](verdict/gpt-transcript-06C.jsonl).

<details><summary>Model for each step</summary>

| Step | Model |
|---|---|
| The rerun step, running it, recording the outputs, the verdict input | Claude Opus 5.5 |
| Verdict on part (c) | GPT 6.3 Astra (thinking high), no other model |
| This page | Claude Opus 5.5 |

</details>

Written with AI assistance: AI models ran the test, judged the result and wrote this page from the recorded output, and no step was checked by hand.
