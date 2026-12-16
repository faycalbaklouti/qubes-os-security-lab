If one action sets `StreamStdin=true`, the next in the same file inherits it unless it sets its own value. `PrivleapCommon.parse_config_file` doesn't reset `current_stream_stdin` between actions. It also accepts duplicate `StreamStdin` keys.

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

Full log: PROOF_URL

Written with AI assistance: AI models found the bug, ran the test on the built package and wrote this text; nobody re-ran the steps by hand.
