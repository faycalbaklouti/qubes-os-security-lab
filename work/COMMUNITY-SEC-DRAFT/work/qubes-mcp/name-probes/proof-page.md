# The hub and AI qubes can test whether a guessed qube name exists

Setup, environment and name mapping: [README.md](README.md).

## What 1.2.0 does

The script ran `/usr/lib/qubes/qrexec-client-vm <name> <service>` in the hub, in the lead `ai-alpha-lead` and in `ai-hub-whonix`, for each name in the table below. `ai-hub-whonix` is a managed qube of the hub on the ordinary template, with the tags `anon-vm` and `sdwdate-gui-client` added, as a Whonix workstation qube carries them. The rules match the tag only.

- For `qubes.GetDate` the input was empty.
- For `qubes.Notifications` the script read the four version bytes that the service sends, wrote them back and closed its input. So no notification was sent.

The script logged the exit code of each call and, for `qubes.GetDate`, its standard output. That output is empty (`out=''`): the test machine had no clock qube set, and then the dom0 service returns without output ([qubes-rpc/qubes.GetDate lines 38-40](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes-rpc/qubes.GetDate#L38-L40)). With a clock qube set, an allowed call prints the date.

[traces/name-probes.before-1.2.0.txt](traces/name-probes.before-1.2.0.txt):

```text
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

| Caller and service | Missing name | Existing qube |
|---|---|---|
| hub, `qubes.GetDate` | 0 | 126 for each of the four tried: `personal`, the stock template `fedora-44-xfce`, a guarded template, a hidden lead |
| hub, a lead or the qube tagged `anon-vm`, `qubes.Notifications` | 0 | 126 for each of the four tried: `personal`, the hub, a guarded template, a hidden lead |
| a lead, `qubes.GetDate` | 0 | 126 for the hub, a guarded template and a hidden lead; 0 for `personal` |

The line `CONTROL whonix GetDate -> @default: rc=126` is the expected refusal of `qubes.GetDate` for a qube tagged `anon-vm`.

After 1.2.0 was installed again the same codes came back: [traces/name-probes.reverted-1.2.0.txt](traces/name-probes.reverted-1.2.0.txt).

## What the project says

- "a qube outside AI space answers exactly like one that does not exist" ([README.md lines 97-98](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md#L97-L98)).
- The services of the hub answer about the names of a hidden project "as about names that do not exist", and those names are random ([README.md lines 38-40](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md#L38-L40)).
- The README lists what still tells the hub whether a name exists ([lines 99-105](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md#L99-L105)). The list has four entries. A create collides inside the reserved prefix. The operator accepts a proposal. A dialog service shows its dialog for a missing name. A call to `@dispvm:<name>` tells disposable templates apart. The two services of this report are not on that list.
- The 0.9.9 changelog treats a free existence check over every qube on the host as a boundary: "An agent could confirm any qube name it could guess" ([CHANGELOG.md lines 3209-3213](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CHANGELOG.md#L3209-L3213)). It adds: "This is a security boundary, not tidiness" ([line 3190](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CHANGELOG.md#L3190)).

<details>
<summary>The same rules in the design document of the project</summary>

- The four accepted name tests: [CLAUDE.md lines 48-54](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CLAUDE.md#L48-L54).
- The label of a hidden project is eight random characters: [CLAUDE.md lines 2241-2242](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CLAUDE.md#L2241-L2242).

</details>

## Why it happens

qrexec turns a target that does not exist into `@default`.

- `qubes.Notifications`: the rulebook allows it only for `@default`, for AI space ([policy/30-mcp-control.policy lines 387-388](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L387-L388)) and for the hub ([line 622](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L622)). The default rule of Qubes 4.3 has the same shape ([qubes-rpc-policy/90-default.policy line 68](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes-rpc-policy/90-default.policy#L68)), so that test should also work on stock Qubes, which was not run.
- `qubes.GetDate` from the hub is allowed only for `@default` and for dom0 ([lines 621 and 623](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L621-L623)).
- For any other existing target a deny matches. Stopped, held and hidden qubes meet the target denies of section A0 ([lines 65](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L65), [73](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L73) and [76](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L76)). For AI space the other targets meet a deny of section A, or line 388. For the hub they meet its catch-all deny ([lines 648-649](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/policy/30-mcp-control.policy#L648-L649)).
- `qubes.GetDate` from a lead or a worker is not ruled by this file for most targets. It reaches the allow of Qubes for any target ([90-default.policy line 35](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes-rpc-policy/90-default.policy#L35)). It is refused only where a target deny of the rulebook matches first: the hub, a lead, a guarded, hidden, held or stopped qube.

## What a hit and a miss cost

This part is read from the rules and from the changelog. The run captured no notices and no dialogs.

- None of the denies involved carries `notify=no`, and a qrexec deny notifies by default ([qrexec/policy/parser.py lines 1113-1115](https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/qrexec/policy/parser.py#L1113-L1115) at v4.3.15). The 1.1.0 changelog reports such a notice for a refused notification call: "Denied: qubes.Notifications" ([CHANGELOG.md lines 98-100](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CHANGELOG.md#L98-L100)). So each hit should raise that notice in dom0.
- A miss is an allow that runs in dom0, so it should raise neither a notice nor a dialog.
- The journal in dom0 keeps every qrexec call ([README.md line 290](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md#L290)).

## The tested rule shape

The second prototype differed from the first only in the rulebook. Both builds included the unrelated changes of the first prototype.

- Added below the source denies of section A0 and below section A1: a deny of `qubes.GetDate` from `@tag:anon-vm` to `@anyvm`. After it, for each of the two services, an allow with `target=dom0` to `@anyvm`, from `@tag:ai-managed` and from the hub.
- Moved below those: the three target denies for stopped, held and hidden qubes.
- Removed: the two `qubes.Notifications` lines in D2 and the `@default` lines for both services in G.

[traces/name-probes.after-second-prototype.txt](traces/name-probes.after-second-prototype.txt):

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

Every call from the hub, the lead and the qube tagged `anon-vm` returned 0 for every qube tried. This run tried the hub as a target in place of the stock template `fedora-44-xfce`. The `qubes.GetDate` call of the qube tagged `anon-vm` itself stayed refused, and `qmcp check` reported GREEN at the end of that file. `@anyvm` matches every named qube except dom0, so the new rules don't cover dom0 as a target, and targets of the form `@dispvm:<name>` were not tried.

The prototype is not a finished fix:

- The deny for `@tag:anon-vm` makes the rulebook govern qubes outside AI space, which a test of the project forbids ([tests/test_policy.py lines 727-734](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/tests/test_policy.py#L727-L734)).
- With these rules and unchanged tests, 4 of the 13 tests in `tests/test_policy.py` fail: `test_sources_are_ours`, `test_every_rule_is_load_bearing`, `test_stock_matrix` and `test_permissive_matrix`. On 1.2.0 all 13 pass. Both results are from a run with the policy parser of qrexec 4.3.15 on 14 Dec 2026: [checks/policy-tests-with-tried-rules.txt](checks/policy-tests-with-tried-rules.txt). The two matrix tests fail on the cases that expect a notification addressed to a qube to be refused ([lines 471-475](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/tests/test_policy.py#L471-L475)).
- Two of the failures come from the expected answers: `test_stock_matrix` and `test_permissive_matrix` expect a notification addressed to a qube to be refused. The other two come from the deny for `@tag:anon-vm`. `test_sources_are_ours` allows only the principals of qubes-mcp as sources ([lines 727-734](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/tests/test_policy.py#L727-L734)). `test_every_rule_is_load_bearing` reports the deny as a rule that decides nothing, because the test fleet has no qube tagged `anon-vm` ([lines 672-701](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/tests/test_policy.py#L672-L701)).
- It reverses a rule that 1.1.0 introduced: a notification "addressed to another qube" is refused ([CHANGELOG.md lines 96-98](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CHANGELOG.md#L96-L98)).
- Targets of the form `@dispvm:<name>` were not tried.

The first prototype had changed only the `qubes.GetDate` rule for AI space. [traces/name-probes.after-first-prototype.txt](traces/name-probes.after-first-prototype.txt) shows that it left the hub call and every `qubes.Notifications` call as before.

## Not shown

- No desktop notice or dialog was captured.
- Stock Qubes without qubes-mcp was not run.

Models used: run and traces by Gemini 4 Neon, review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, page by Claude Fable 5.2 and Claude Opus 5.5.
