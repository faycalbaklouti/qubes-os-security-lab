# Source lines behind the permalinks in body.md (QubesOS/qubes-issues#11380)

## qubes-video-companion at 59c77ad47812a9d540879420c1687540ee093257: sender/webcam.py lines 25,45

```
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
```

## qubes-video-companion at 59c77ad47812a9d540879420c1687540ee093257: qubes-rpc/policies/90-default-video-companion.policy lines 1,16

```
     1	## Do not modify this file, create a new policy file with a lower number in the
     2	## filename instead. For example `30-user.policy`.
     3	
     4	###
     5	### Policy Qubes Video Companion policy
     6	###
     7	
     8	qvc.ScreenShare * @anyvm @dispvm  allow
     9	qvc.ScreenShare * @anyvm @adminvm ask
    10	qvc.ScreenShare * @anyvm @anyvm   ask
    11	
    12	qvc.Webcam * @anyvm @adminvm ask
    13	qvc.Webcam * @anyvm @default ask
    14	qvc.Webcam * @anyvm sys-usb  ask
```

59c77ad4 is origin/release4.3 (version 4.3.2-1).
