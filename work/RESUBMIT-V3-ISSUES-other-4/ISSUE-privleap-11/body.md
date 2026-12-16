In `PrivleapCommon.parse_config_file` (`f78dcfdd`), `current_stream_stdin` is not reset when starting a new `[action:...]` section (and duplicate `StreamStdin` keys are accepted). The next action in the same file inherits `StreamStdin=true` if it omits the key.

Expected: `StreamStdin` applies only to its action. Repeating it in one section is a configuration error.

<details><summary>privleap 3:7.2-1 built from f78dcfdd</summary>

On a Whonix-Workstation 18 qube:

```
# /etc/privleap/conf.d/stdin-test.conf
[action:first]
Command=/usr/bin/true
AuthorizedUsers=user
StreamStdin=true

[action:second]
Command=/usr/bin/cat
AuthorizedUsers=user

# /etc/privleap/conf.d/dup-test.conf
[action:dup]
Command=/usr/bin/cat
AuthorizedUsers=user
StreamStdin=false
StreamStdin=true

$ printf 'hello from stdin\n' | leaprun second
hello from stdin
$ printf 'hello from stdin\n' | leaprun dup
hello from stdin
```

Both commands exit 0.

</details>

Full log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/Kicksecure__privleap__issue-11-v3/README.md

Written with AI assistance: AI models found the bug, ran the test on the built package and wrote this text; nobody re-ran the steps by hand.
