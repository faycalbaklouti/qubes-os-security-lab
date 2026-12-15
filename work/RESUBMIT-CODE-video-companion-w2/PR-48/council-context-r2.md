# Context for the PR 48 revision (round 2), base main b9a06e9

## Revised PLAN.md (decisions after round 1)
# PLAN: QubesOS/qubes-video-companion#48, revision by its code author

## Problem

When another qube calls `qvc.Webcam+<port>` with a port other than `dev-video0`, the sender prints "Unsupported webcam port ..." and carries on: it streams `/dev/video0` anyway. marmarek's `4dcf565` says the opposite: "Currently support only one value: "dev-video0" and refuse others."

## Owner note (qubes-code-quality C1.2)

1. Owner: `Webcam.__init__` in `sender/webcam.py`, which parses the service argument.
2. Existing idiom: every other invalid argument in that function prints its message and calls `sys.exit(1)` (three places, lines 46-64).
3. Sibling: `qubes-rpc/services/qvc.WebcamDetach` refuses any port other than `dev-video0` (`exit 2`). The sender keeps its own exit status 1, consistent within the sender.
4. Places this patch changes: one line, `sys.exit(1)` after the existing message.

## Options

A. Keep the code (one added `sys.exit(1)`, tree `2f7bda2e`) and replace only the commit message. The current body carries a test report for tests that aren't in the repository ("4 fail on main, 5/5 pass with fix") and says "Not tested live on a webcam", which stopped being true on 12 Dec.
B. Keep code and message as they are, with no force-push. The outdated test report stays in signed history.
C. Check the port in the shell wrapper `qubes-rpc/services/qvc.Webcam`, as `qvc.WebcamDetach` does. That is a second place doing the job the Python argument parser already owns.

## Maintainers' preference, with evidence

- The fix completes marmarek's own stated intent (`4dcf565`) with the idiom his function already uses three times.
- Commit bodies here give the reason in one or two sentences (guide section 5, `e65cb72`) and carry no test reports. `webcam:` is an existing prefix (`69a1bcb`, `ce725b8`), so the subject and the PR title stay.

## Verification

The code doesn't change. The live run will still be repeated with all three arms, because the proof of 12 Dec had only stock and PR:
- the sender package built from `main` (`b9a06e9`), from this commit, and from this commit plus `git revert`;
- each installed in turn in a throwaway backend qube on Qubes OS 4.3.2 (perf3bm, KSM off) with the `vivid` virtual webcam;
- `qrexec-client-vm <backend> qvc.Webcam+dev-video1` from a second throwaway qube, recording the exit status, bytes received and the sender's message.

The normal-use regression: `qvc.Webcam` with no argument and with `dev-video0` still streams. Then CI's shellcheck and pylint run on base and head.

The integration tests (`tests/qvctests/integ.py`) aren't run. They are `qubes.tests.SystemTestCase` classes that start their own qubesd (core-admin `qubes/tests/__init__.py:918`) and need QVC installed in the template, which the shared hosts don't allow. openQA runs them. Their webcam tests use the default port, which this change doesn't touch.

## Choice

A, after round 1 (GPT 6.3 Astra: A). Commit `1dd8d145`, tree `2f7bda2e` (unchanged), message:

    webcam: exit non-zero on unsupported port IDs

    The sender prints an error for a port other than dev-video0 but still
    streams the default camera, although 4dcf565 meant to refuse such ports.

    Fixes QubesOS/qubes-issues#11380

## Old commit message on the PR head 63d4b5b (replaced)
```
webcam: exit non-zero on unsupported port IDs

`sender/webcam.py` logs an unsupported-port message when `untrusted_port_id != 'dev-video0'` without calling `sys.exit(1)`, continuing to stream `/dev/video0` under an untracked QubesDB path.

Exit non-zero immediately on unsupported port IDs (matching commit `4dcf565`).

Tested with unit tests (`4` fail on `main`, `5/5` pass with fix). Not tested live on a webcam.

Fixes QubesOS/qubes-issues#11380

```

## sender/webcam.py after the commit, lines 25-76 (numbered)
```python
    25	    def __init__(self, *, untrusted_arg: str):
    26	        self.port_id = "dev-video0"
    27	
    28	        if untrusted_arg:
    29	            if untrusted_arg.startswith("dev-"):
    30	                # first arg may be a port id, and then optional resolution arg
    31	                if "+" in untrusted_arg:
    32	                    untrusted_port_id, untrusted_arg = (
    33	                        untrusted_arg.split("+", 1)
    34	                    )
    35	                else:
    36	                    untrusted_port_id, untrusted_arg = untrusted_arg, None
    37	
    38	                # currently support only a single port: "dev-video0"
    39	                if untrusted_port_id != "dev-video0":
    40	                    print(f"Unsupported webcam port ({untrusted_port_id}), "
    41	                           "only 'dev-video0' supported", file=sys.stderr)
    42	                    sys.exit(1)
    43	                self.port_id = untrusted_port_id
    44	
    45	        if untrusted_arg:
    46	            def parse_int(untrusted_decimal: bytes) -> int:
    47	                if not ((1 <= len(untrusted_decimal) <= 4) and
    48	                        untrusted_decimal.isdigit() and
    49	                        untrusted_decimal[0] != "0"):
    50	                    print("Invalid argument " + untrusted_arg + ": bad number",
    51	                          file=sys.stderr)
    52	                    sys.exit(1)
    53	                return int(untrusted_decimal, 10)
    54	            if len(untrusted_arg) > 14:
    55	                # qrexec has already sanitized the argument to some degree,
    56	                # so this is safe
    57	                print("Invalid argument " + untrusted_arg +
    58	                      ": too long (limit 14 bytes)", file=sys.stderr)
    59	                sys.exit(1)
    60	            arg_list = untrusted_arg.split("+", 4)
    61	            if len(arg_list) != 3:
    62	                print("Invalid argument " + untrusted_arg +
    63	                      ": wrong number of integers (expected 3)",
    64	                      file=sys.stderr)
    65	                sys.exit(1)
    66	            ( self.untrusted_requested_width
    67	            , self.untrusted_requested_height
    68	            , self.untrusted_requested_fps
    69	            ) = map(parse_int, arg_list)
    70	        else:
    71	            self.untrusted_requested_width = 0
    72	            self.untrusted_requested_height = 0
    73	            self.untrusted_requested_fps = 0
    74	
    75	        self.pidfile = None
    76	
```

## Commit 4dcf565 (marmarek)
```
4dcf565 Marek Marczykowski-Górecki
Add placeholder for camera selection support

Support "port id" parameter for qvc.Webcam service, to select camera
device. If used together with preferred resolution, port id must come
first.

Currently support only one value: "dev-video0" and refuse others.
Enumerating devices, and resolving port id to actual device will come
later.

QubesOS/qubes-issues#10407

```

## Round 1 (plan) critique by GPT 6.3 Astra and the author's responses
# Responses, council RESUBMIT-CODE-video-companion-w2-48 round 1 (plan)

Author: Claude Opus 5.5 (writer gate; Fable 5.2 unavailable at lane start). The round is `incomplete`: GPT 6.3 Astra answered, and both Gemini critics (4 Neon, 4 Carbon) timed out at 900 s with empty answers, which counts as not done. Round 2 runs again with both other families. `git diff --shortstat` against `main`: before the round `1 file changed, 1 insertion(+)` (PR head `63d4b5b`); after it the same, because the tree `2f7bda2e` is unchanged and only the commit message is new (`1dd8d145`).

## GPT 6.3 Astra

BLOCKING
1. "The stock arm doubles as the reverted arm". Accepted. The live run is repeated with three separate arms: the sender built from `main` `b9a06e9`, from commit `1dd8d145`, and from `1dd8d145` plus `git revert`. Each is installed in a throwaway backend qube with `vivid` on Qubes OS 4.3.2 (perf3bm), followed by `qrexec-client-vm <backend> qvc.Webcam+dev-video1` from a second throwaway qube. PLAN.md, Verification.
2. Integration and lint checks missing. Lint accepted: CI's two commands (`shellcheck -x -e SC1117 ...`, `PYTHONPATH=ci/test-packages pylint-3 $(find sender receiver scripts -type f -name '*.py')`, with CI's packages) run on base and head in a Fedora container. The integration suite is rejected for this lane, with the reason: `tests/qvctests/integ.py` subclasses `qubes.tests.extra.ExtraTestCase`, a `qubes.tests.SystemTestCase`, which starts its own qubesd servers (qubes-core-admin `qubes/tests/__init__.py:918`). It also needs QVC installed in the template (`setUp` skips otherwise). Neither is allowed on the shared bare-metal hosts, and openQA runs these tests. Their webcam tests use the default port (`qvc.Webcam` without an argument, `qvm-device` with `dev-video0`), which the one-line change doesn't touch, and the live regression covers the same `vivid` source.

NON-BLOCKING
3. Keep the check in `Webcam.__init__`, exit 1. Agreed, no change.
4. Present tense, name the sender. Fixed in the message: "The sender prints an error for a port other than dev-video0 but still streams the default camera, although 4dcf565 meant to refuse such ports."
5. Delete "Exit like the other argument checks do." Fixed (deleted).
6. Keep the `webcam:` subject, the PR title and `Fixes QubesOS/qubes-issues#11380`. Agreed, no change.
7. Remove the obsolete test report and the QubesDB claim from the commit. Fixed: neither is in the new message.
8. PLAN wording "runs to 191 characters". Fixed: PLAN.md gives the outdated test report as the reason.

CHOICE A: adopted.
