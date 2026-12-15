# Context for PR 48 (QubesOS/qubes-video-companion), base main b9a06e9

## Current PR head 63d4b5b diff against main
```diff
diff --git a/sender/webcam.py b/sender/webcam.py
index 92d5c22..828512a 100644
--- a/sender/webcam.py
+++ b/sender/webcam.py
@@ -39,6 +39,7 @@ class Webcam(Service):
                 if untrusted_port_id != "dev-video0":
                     print(f"Unsupported webcam port ({untrusted_port_id}), "
                            "only 'dev-video0' supported", file=sys.stderr)
+                    sys.exit(1)
                 self.port_id = untrusted_port_id
 
         if untrusted_arg:
```

## Current commit message
```
webcam: exit non-zero on unsupported port IDs

`sender/webcam.py` logs an unsupported-port message when `untrusted_port_id != 'dev-video0'` without calling `sys.exit(1)`, continuing to stream `/dev/video0` under an untracked QubesDB path.

Exit non-zero immediately on unsupported port IDs (matching commit `4dcf565`).

Tested with unit tests (`4` fail on `main`, `5/5` pass with fix). Not tested live on a webcam.

Fixes QubesOS/qubes-issues#11380

```

## sender/webcam.py on main, lines 18-76 (numbered)
```python
    18	class Webcam(Service):
    19	    """Webcam video source class"""
    20	
    21	    untrusted_requested_width: int
    22	    untrusted_requested_height: int
    23	    untrusted_requested_fps: int
    24	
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
    42	                self.port_id = untrusted_port_id
    43	
    44	        if untrusted_arg:
    45	            def parse_int(untrusted_decimal: bytes) -> int:
    46	                if not ((1 <= len(untrusted_decimal) <= 4) and
    47	                        untrusted_decimal.isdigit() and
    48	                        untrusted_decimal[0] != "0"):
    49	                    print("Invalid argument " + untrusted_arg + ": bad number",
    50	                          file=sys.stderr)
    51	                    sys.exit(1)
    52	                return int(untrusted_decimal, 10)
    53	            if len(untrusted_arg) > 14:
    54	                # qrexec has already sanitized the argument to some degree,
    55	                # so this is safe
    56	                print("Invalid argument " + untrusted_arg +
    57	                      ": too long (limit 14 bytes)", file=sys.stderr)
    58	                sys.exit(1)
    59	            arg_list = untrusted_arg.split("+", 4)
    60	            if len(arg_list) != 3:
    61	                print("Invalid argument " + untrusted_arg +
    62	                      ": wrong number of integers (expected 3)",
    63	                      file=sys.stderr)
    64	                sys.exit(1)
    65	            ( self.untrusted_requested_width
    66	            , self.untrusted_requested_height
    67	            , self.untrusted_requested_fps
    68	            ) = map(parse_int, arg_list)
    69	        else:
    70	            self.untrusted_requested_width = 0
    71	            self.untrusted_requested_height = 0
    72	            self.untrusted_requested_fps = 0
    73	
    74	        self.pidfile = None
    75	
    76	        Service.main(self)
```

## qubes-rpc/services/qvc.WebcamDetach on main
```sh
     1	#!/bin/sh
     2	
     3	portid="$1"
     4	
     5	if [ "$portid" != "dev-video0" ]; then
     6	    echo "Unsupported port id!" >&2
     7	    exit 2
     8	fi
     9	
    10	pidfile="/run/qubes/qvc-webcam-$portid"
    11	if [ -r "$pidfile" ]; then
    12	    pid="$(cat "$pidfile")"
    13	    # safety check, just in case the process exited without cleaning up
    14	    if ! grep -q webcam.py "/proc/$pid/cmdline" 2>/dev/null; then
    15	        # can't kill...
    16	        rm -f "$pidfile"
    17	        echo "Can't find QVC process (PID $pid), already exited?" >&2
    18	        exit 1
    19	    fi
    20	    kill -- "$pid"
    21	fi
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

## Subjects with a webcam prefix in history
```
69a1bcb Marek Marczykowski-Górecki webcam: ignore fractional FPS
ce725b8 Marek Marczykowski-Górecki webcam: workaround gstreamer bug for video/x-raw source
9bb6481 Marek Marczykowski-Górecki sender/webcam: support raw source stream too
26f91b6 Elliot Killick qvc.Webcam: fix pipeline on sys-usb
```

## The issue this fixes: QubesOS/qubes-issues#11380 (bug:low, P: minor; no maintainer comments). The PR has no review or comment. A live proof on bare-metal Qubes OS 4.3.2 (12 Dec) showed the stock sender streaming 1,073,733,632 bytes in 10 s for qvc.Webcam+dev-video1 and the PR sender exiting 1 with 0 bytes; the normal share still worked.
