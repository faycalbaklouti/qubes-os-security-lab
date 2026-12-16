# qubes-doc: the "Opening a single TCP port" recipe opens every TCP port of the target qube

A compromised client qube can connect to every TCP port that listens on localhost in the target qube. This holds for users who followed the firewall page's recipe for opening one TCP port between two network-isolated qubes. That qube controls only its own qrexec calls. The boundary is the qrexec policy in dom0: the user meant to open port 444, and the rules of the recipe allow every port, without a prompt. This matters when the target qube runs a second local service. Shown on Qubes OS 4.3.2: a service on port 8443, named in no policy rule, answered the client qube.

QubesOS/qubes-doc#1787 names the port in the rules of examples 1 and 2 (`+444`), as example 3 already does. With that rule dom0 refused the same call. The section is "Opening a single TCP port to other network-isolated qube" in `user/security-in-qubes/firewall.rst`.

```
tested tree   a21020259af9b1281331ed85d577d952d69df073
commit        a7918c812f266cea01c90695e00db3c5a89345bb (one commit, as tested)
on the PR     d7a88f06d8549fb1d0694e9b298017bcdbd75a06 (the same tree and message, signed)
base          qubes-doc main 43dfee9c459220c6460312505deecd9e7cc1e681
```

## On what grounds this is a security item

The first paragraph has the grounds. These details belong to them.

The page itself names the client qube `untrusted`.

The policy file that Qubes OS ships warns about this service: `qubes.ConnectTCP` "is dangerous and allows any qube to access any other qube TCP port". It denies the service by default, and its own example names a port. These lines are quoted at the top of `logs/connecttcp.txt`.

The precondition is a second service that the user runs in the target qube. The stock Fedora 44 app qube in the test listened on no 127.0.0.1 port. Only systemd-resolved listened, on 127.0.0.53 and 127.0.0.54, which the service doesn't reach (shown in the log).

Nothing beyond the answer from port 8443 was demonstrated.

## Result

The run was on Qubes OS 4.3.2 on bare metal, with three throwaway app qubes that have no net qube.

```
dom0        qubes-core-qrexec-dom0-4.3.15-1.fc41, qubes-core-dom0-4.3.53-1.fc41 (from qubes-dom0-current), Xen 4.19.6
template    fedora-44-xfce: qubes-core-agent-4.3.48-1.fc44, qubes-core-qrexec-4.3.15-1.fc44, socat-1.8.1.3-1.fc44
listeners   mytcp-service: python3 -m http.server on 127.0.0.1, ports 444 (the service the page opens),
            8443 (a second service) and 445
            mytcp-service-bis: the same on port 445
```

| Policy file contains | port 444 | port 8443 (in no rule) | port 445 (example 3) |
|---|---|---|---|
| page, example 1 (`*`) | reached | reached | |
| page, example 2 (`*`) | reached | reached | |
| page, example 1, then example 3's `+445` rule | reached | | answered by `mytcp-service`, not `mytcp-service-bis` |
| changed example 1 (`+444`) | reached | `Request refused` | |
| changed example 2 (`+444`) | reached | `Request refused` | |
| changed example 1, then example 3's `+445` rule | reached | `Request refused` | answered by `mytcp-service-bis` |
| changed example 1, example 4 (systemd units) | reached | | |
| change reverted, example 1 (`*`) | reached | reached | |
| change reverted, example 2 (`*`) | | reached | |
| change reverted, example 1, then example 3's rule | | | answered by `mytcp-service` |

With the page's rule dom0 also allowed a call to port 22, where nothing listened. With `+444` dom0 refused ports 8443 and 22 with `denied by policy /etc/qubes/policy.d/90-default.policy:22`.

In the page's order the rule of example 3 never matches: qrexec uses the first matching rule, and the `*` rule comes first.

## What has to keep working with the change, and does

The commands are the page's own, and the log has each of them.

- Example 1: both forms of the `qvm-connect-tcp` call, then `curl` to port 444.
- Example 2: the call with local port 10444, then `curl` to that port.
- Example 3: port 445 reaches `mytcp-service-bis` when its rule stands below the rule of example 1.
- Example 4: the two systemd units and the three `rc.local` lines from the page, then a restart of the qube. The socket is active and port 444 reaches the service.
- The documentation builds the way Read the Docs builds it, with warnings as errors: 0 warnings on `main` and with the change (`logs/sphinx-build.txt`).

## Not tested

Debian templates, and the `sys-gui-vnc` setup that `user/advanced-topics/gui-domain.rst` sends to this section.

## Names in the log

The run used a test host that other tests share. The three qubes, the policy file and the work directory of the script had unique names there. In the log and in the script they carry the page's names. Nothing else in the log was changed. The run held the lock of that host against package changes, and `rpm -q` shows the same dom0 packages at the start and at the end of the log.

## Files

- `logs/connecttcp.txt`: every command and its output.
- `logs/sphinx-build.txt`: the documentation build of `main` and of the change, the lint result, and the policy lines read back from the built page.
- `scripts/connecttcp.sh`: the steps, run in dom0.
- `patch/`: the change.

Written with AI assistance: AI models did every step on this page, and no one checked the results by hand.

<!-- models: QubesOS/qubes-doc#1787 -->
## Models used for each step of QubesOS/qubes-doc#1787

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Opus 5.5 (lane EXP-U28, session st_01a27016, 13-14 Dec, one model on the anthropic and ai-gateway-anthropic routes; RESUBMIT-ATTRIB/attribution.json, entry QubesOS/qubes-doc#1787, step finding) |
| verification | Claude Fable 5.2 (lane EXP-U28-ver, session st_01a27308, every assistant message claude-fable-5-2; attribution.json step verification); the end-to-end runs on the proof page, on bare-metal Qubes OS 4.3.2 on 14 Dec: Claude Fable 5.2 (lane RESUBMIT-CODE-doc, /srv/lanes/RESUBMIT-CODE-doc/out.jsonl on aws2, 279 of 279 assistant records claude-fable-5-2); before the first post the Claude Opus 5.5 judge JQ-EXP-U28-DOC also re-ran the check (JUDGE-QUEUE/done/EXP-U28-qubes-doc-connecttcp-single-port.md) |
| code | Claude Fable 5.2 (lane RESUBMIT-CODE-doc, 14 Dec): commit a7918c81 and its message, signed and pushed as d7a88f06 with the same tree a2102025; both changed lines typed in its own checkout from main (out.jsonl record 30775). The same two lines were first written by Claude Opus 5.5 (lane EXP-U28, attribution.json step patch). Kept unchanged by this lane. |
| review | Gemini 4 Neon: review of the first head (lane EXP-U28-DOC-GEMINI-REVIEW, 14 Dec, 23 of 23 messages gemini-4-neon); none of its wording is in the current commit, Claude Opus 5.5: judge session JQ-EXP-U28-DOC, which opened the PR (14 Dec), GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5: council RESUBMIT-doc-1787 rounds 1 to 3 (plan, patch, shape with ship on tree a2102025, 14 Dec), GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5: council RESUBMIT-PROSE-doc-1787 rounds 1 to 4 on the previous description (15 Dec), which this one replaces, GPT 6.3 Astra: this lane's plan round 1, removal-only shape round 1 (ship, 0 blocking points) and cut-only prose rounds 1 and 2 with reader test (16 Dec; actual model gpt-6.3-astra in every round) |
| text | Claude Opus 5.5: the description, written by prose_writer.py in a clean context (16 Dec, third attempt kept, MODEL.txt claude-opus-5-5) and cut by the prose rounds; fact sheet, plan, decision, the disclosure sentence and the two changed lines of the proof README by Claude Opus 5.5 in this lane (/srv/lanes/RESUBMIT-V3-doc/out.jsonl, every assistant record claude-opus-5-5 on the anthropic and ai-gateway-anthropic routes); the rest of the proof README by Claude Fable 5.2 (lane RESUBMIT-CODE-doc, 14 Dec). The earlier descriptions, by Claude Fable 5.2 and Claude Opus 5.5, are replaced completely. |
| kind judgement | sec:low by Claude Fable 5.2 (lane EXP-U28-ver, SUMMARY.md 'Kind and priority'), confirmed by Gemini 4 Neon (lane EXP-U28-DOC-GEMINI-REVIEW, VERDICT.md 'confirmed [sec:low]'); kept by Claude Opus 5.5 in this lane and by GPT 6.3 Astra in plan round 1 (16 Dec) |
<!-- /models: QubesOS/qubes-doc#1787 -->
