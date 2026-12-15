# Source lines behind the permalinks in body.md (QubesOS/qubes-issues#11373)

## qubes-core-admin at 16d5a7333423497c0dcfd4ced50a69e958b0743b: qubes-rpc/qubes.GetDate lines 36,53

```
    36	    app = qubesadmin.Qubes()
    37	
    38	    clockvm = app.clockvm
    39	    if clockvm is None:
    40	        return
    41	
    42	    if clockvm.klass == 'AdminVM' or not clockvm.is_running():
    43	        env = {**os.environ, "LC_ALL": "C"}
    44	        # print dom0 time if clockvm is dom0 or is not running
    45	        date_arg = "-Ins" if arg else "-Iseconds"
    46	        os.execve("/usr/bin/date", ("date", "-u", date_arg), env)
    47	    else:
    48	        # passthrough request to the clockvm
    49	        p = clockvm.run_service("qubes.GetDate" + arg, stdout=None, stdin=subprocess.DEVNULL)
    50	        p.wait()
    51	
    52	if __name__ == '__main__':
    53	    main(sys.argv)
```

## qubes-core-admin at 16d5a7333423497c0dcfd4ced50a69e958b0743b: qubes-rpc-policy/90-default.policy lines 33,36

```
    33	# Get current date/time
    34	qubes.GetDate           *           @tag:anon-vm    @anyvm      deny
    35	qubes.GetDate           *           @anyvm          @anyvm      allow target=dom0
    36	
```

16d5a733 is tag v4.3.53 (qubes-core-dom0 4.3.53).
