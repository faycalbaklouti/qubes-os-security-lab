Title: The hub and AI qubes can test whether a guessed qube name exists [sec:low]

A compromised agent can test whether a qube name it guesses exists, even for qubes the rulebook hides from it. It can run the test from the hub or from a qube in AI space, as long as the caller isn't stopped or held. It only needs to control the target of its own qrexec calls. Two Qubes services that run in dom0 answer a call for a missing name with exit 0. For an existing qube that the rulebook refuses, the call exits 126. The [README](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L97-L98) says a qube outside AI space "answers exactly like one that does not exist". It says the hub's services answer about the names of a hidden project ["as about names that do not exist"](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L38-L40). The test works on a default 1.2.0 install, with the rulebook as shipped and the default rules of Qubes. I tested it on Qubes OS 4.3.2: from the hub, both services told a missing name from each existing qube tried, in and outside AI space. From a lead and from a managed qube tagged `anon-vm`, as Whonix workstation qubes are, the notification service did the same.

I didn't record the screen. Going by the rules, a call for a missing name should raise neither a dialog nor a notice, and a refused call should raise the Qubes "Denied" notice. The journal in dom0 logs every call. Hidden projects get random names, which resist guessing, but names like `vault` or `work` don't. The README [accepts four name tests](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L99-L105). Each needs an operator action or covers only certain names, and these two services aren't among them.

I tested commit `9bf3b7d` with qubes-core-qrexec 4.3.15. `personal` was a qube outside AI space. In the hub, the test script ran these two commands, shown with role names, each with empty input:

```
/usr/lib/qubes/qrexec-client-vm no-such-qube qubes.GetDate
/usr/lib/qubes/qrexec-client-vm personal qubes.GetDate
```

I expected the same exit code for both. The first returned 0 and the second 126. For `qubes.Notifications` the script completed only the version handshake and sent no notification. The table gives the exit codes for the guessed names:

| Caller and service | Missing name | Existing qube |
|---|---|---|
| hub, `qubes.GetDate` | 0 | 126 for `personal`, a stock template, a guarded template and a hidden lead |
| hub, a lead or a qube tagged `anon-vm`, `qubes.Notifications` | 0 | 126 for `personal`, the hub, a guarded template and a hidden lead |
| a lead, `qubes.GetDate` | 0 | 126 for the hub, a guarded template and a hidden lead; 0 for `personal` |

qrexec turns a missing target into `@default`. For AI space and for the hub, the rulebook allows `qubes.Notifications` only to that target ([AI space](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L387-L388), [hub](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L622)). The notification allow has the same shape as the [default rule of Qubes 4.3](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes-rpc-policy/90-default.policy#L68). The rulebook allows the hub `qubes.GetDate` [only to `@default` and dom0](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L621-L623). Any other existing target meets a deny in the rulebook. For the hub, the last of those denies is the [catch-all deny](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L648-L649). From a lead or a worker without the `anon-vm` tag, the date service falls through to the [default rule in Qubes](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes-rpc-policy/90-default.policy#L35) for most targets. So a call to `personal` returns 0 like a missing name. The rulebook refuses the date call only where one of its target denies matches first. Besides dom0, those cover the hub, a lead, and guarded, hidden, held or stopped qubes.

I see two ways to settle this. The first is to answer alike for every target, since both services run in dom0 and never touch the named qube. The [`qubes.Filecopy`](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L610-L612) rule in the rulebook already treats a missing name like an existing qube outside AI space, so that its ask reveals no qube names. The second is to add these two services to the accepted name tests. You could also settle the two services separately.

I tried the first in a prototype build that also carried unrelated changes. The new rules allowed both services to `@anyvm`, which covers a missing name and every qube but dom0, and ran them in dom0. Every call in that run returned 0, except the expected refusal of the date call from the qube tagged `anon-vm`.

The prototype isn't a finished fix. For both services, three target denies of section A0 had to move below the new allows, although the rulebook says they ["sit above every allow in this file"](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L51-L53). Each service also has its own cost. To keep the date service refused to callers tagged `anon-vm`, as Qubes refuses it, the prototype needs a rule whose source is `@tag:anon-vm`. That rule makes the rulebook govern qubes outside AI space. The new allow for AI space also decides its clock-sync request to `@default`, which 1.2.0 leaves to Qubes. For the notification service, the prototype reverses the [1.1.0 rule](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CHANGELOG.md?plain=1#L96-L98) that a notification addressed to another qube is refused.

With the prototype rules, four of the 13 tests in `tests/test_policy.py` fail. Two expect a notification addressed to another qube to be refused, and one of them also expects the rulebook to leave the clock-sync request of AI space to Qubes. The other two object to the deny for `@tag:anon-vm`: it governs qubes outside AI space, and it decides nothing, because the test fleet has no qube tagged `anon-vm`.

Which behaviour do you want for each service?

Setup and all runs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/alex-schose__qubes-mcp__v1.2.0-review/name-probes.md

<details>
<summary>1.2.0 as released: exit codes of both services for a missing name and for existing qubes</summary>

Qube names are role names. The hidden lead had a random name. `whonix` in the log is the managed qube tagged `anon-vm`. For `qubes.Notifications` the script ran `/usr/lib/qubes/qrexec-client-vm <name> qubes.Notifications`, read the four version bytes the service sends, wrote them back and closed its input. The `CONTROL` line is the expected refusal of `qubes.GetDate` for a qube tagged `anon-vm`. `out=''` is empty because the test machine had no clock qube set. The dom0 service then [returns without output](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes-rpc/qubes.GetDate#L38-L40).

```text
================ RUN: BEFORE (unmodified v1.2.0 9bf3b7d) ================

--- qubes.GetDate from ai-alpha-lead ---
  lead GetDate -> missing      (no-such-qube): rc=0 out=''
  lead GetDate -> outside      (personal): rc=0 out=''
  lead GetDate -> hub          (mcp-control): rc=126 out=''
  lead GetDate -> guarded-tpl  (ai-template): rc=126 out=''
  lead GetDate -> hidden-lead  (ai-anonhid-lead): rc=126 out=''
  CONTROL whonix GetDate -> @default: rc=126 out=''

--- qubes.GetDate from hub (mcp-control) ---
  hub  GetDate -> missing      (no-such-qube): rc=0 out=''
  hub  GetDate -> outside      (personal): rc=126 out=''
  hub  GetDate -> fedora-tpl   (fedora-44-xfce): rc=126 out=''
  hub  GetDate -> guarded-tpl  (ai-template): rc=126 out=''
  hub  GetDate -> hidden-lead  (ai-anonhid-lead): rc=126 out=''

--- qubes.Notifications (version handshake + EOF, 0 desktop notifications) ---
  hub    Notif -> missing      (no-such-qube): rc=0 ver_hex=00000100 ver_len=4
  hub    Notif -> outside      (personal): rc=126 ver_hex= ver_len=0
  hub    Notif -> hub          (mcp-control): rc=126 ver_hex= ver_len=0
  hub    Notif -> guarded-tpl  (ai-template): rc=126 ver_hex= ver_len=0
  hub    Notif -> hidden-lead  (ai-anonhid-lead): rc=126 ver_hex= ver_len=0
  lead   Notif -> missing      (no-such-qube): rc=0 ver_hex=00000100 ver_len=4
  lead   Notif -> outside      (personal): rc=126 ver_hex= ver_len=0
  lead   Notif -> hub          (mcp-control): rc=126 ver_hex= ver_len=0
  lead   Notif -> guarded-tpl  (ai-template): rc=126 ver_hex= ver_len=0
  lead   Notif -> hidden-lead  (ai-anonhid-lead): rc=126 ver_hex= ver_len=0
  whonix Notif -> missing      (no-such-qube): rc=0 ver_hex=00000100 ver_len=4
  whonix Notif -> outside      (personal): rc=126 ver_hex= ver_len=0
  whonix Notif -> hub          (mcp-control): rc=126 ver_hex= ver_len=0
  whonix Notif -> guarded-tpl  (ai-template): rc=126 ver_hex= ver_len=0
  whonix Notif -> hidden-lead  (ai-anonhid-lead): rc=126 ver_hex= ver_len=0
```

</details>

<details>
<summary>Prototype rules: 0 for every qube tried, while the date call of the anon-vm qube stays refused</summary>

The header says second prototype because a first rule change left the hub's date calls and the notification calls as before. This run tried the hub as a target in place of the stock template. Reinstalling 1.2.0 afterwards brought back the first result. The proof page links the trace of that reinstall.

```text
================ RUN: AFTER (second prototype: GetDate and Notifications rules) ================
  GetDate -> missing      (no-such-qube): lead_rc=0 hub_rc=0
  GetDate -> outside      (personal): lead_rc=0 hub_rc=0
  GetDate -> hub          (mcp-control): lead_rc=0 hub_rc=0
  GetDate -> guarded-tpl  (ai-template): lead_rc=0 hub_rc=0
  GetDate -> hidden-lead  (ai-anonhid-lead): lead_rc=0 hub_rc=0
  CONTROL whonix GetDate -> @default: rc=126
  hub    Notif -> missing      (no-such-qube): rc=0 ver_hex=00000100 ver_len=4
  hub    Notif -> outside      (personal): rc=0 ver_hex=00000100 ver_len=4
  hub    Notif -> hub          (mcp-control): rc=0 ver_hex=00000100 ver_len=4
  hub    Notif -> guarded-tpl  (ai-template): rc=0 ver_hex=00000100 ver_len=4
  hub    Notif -> hidden-lead  (ai-anonhid-lead): rc=0 ver_hex=00000100 ver_len=4
  lead   Notif -> missing      (no-such-qube): rc=0 ver_hex=00000100 ver_len=4
  lead   Notif -> outside      (personal): rc=0 ver_hex=00000100 ver_len=4
  lead   Notif -> hub          (mcp-control): rc=0 ver_hex=00000100 ver_len=4
  lead   Notif -> guarded-tpl  (ai-template): rc=0 ver_hex=00000100 ver_len=4
  lead   Notif -> hidden-lead  (ai-anonhid-lead): rc=0 ver_hex=00000100 ver_len=4
  whonix Notif -> missing      (no-such-qube): rc=0 ver_hex=00000100 ver_len=4
  whonix Notif -> outside      (personal): rc=0 ver_hex=00000100 ver_len=4
  whonix Notif -> hub          (mcp-control): rc=0 ver_hex=00000100 ver_len=4
  whonix Notif -> guarded-tpl  (ai-template): rc=0 ver_hex=00000100 ver_len=4
  whonix Notif -> hidden-lead  (ai-anonhid-lead): rc=0 ver_hex=00000100 ver_len=4
```

</details>

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification by Gemini 4 Neon, prototype by Gemini 4 Neon, review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Fable 5.2 and Claude Opus 5.5.
Written with AI assistance.
