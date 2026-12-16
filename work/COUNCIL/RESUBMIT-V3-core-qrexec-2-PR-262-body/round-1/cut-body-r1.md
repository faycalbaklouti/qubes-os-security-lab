A bad registration can prevent the policy from loading. Until someone fixes the file, qrexec denies every call that needs that policy. `policy.RegisterArgument` appends a rule to `60-registered-arguments.policy` without checking the service name from the call's argument. The parser rejects the rule if the name contains `+` or is empty. This requires a policy that lets a qube register arguments for any service name. Under the documented `+u2f.Authenticate` rule, the line always parses.

The script now formats the rule and checks it with `Rule.from_line()`. On a parse error, the script refuses registration as it would a duplicate, reports the parser's reason and writes nothing.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 on 16 December, with real qrexec calls from a test qube and both policy directories pointed at a scratch directory. Both 4.3.15 and `main` wrote rules for names containing `+` and for empty names. The parser rejected the resulting file. The fixed script refused both names, wrote nothing and left the policy loadable. With the patched dom0 package, a normal registration wrote the rule, the registered call ran and duplicate registration was refused. I kept the bad line out of the live policy, so the denial of all affected calls follows from the source, not the run (full logs: PROOF_URL).

</details>

<details><summary>Decisive lines</summary>

```
######## main
-- qube-backend -> qube-frontend, test.Reg-main+test.Reg+X (a service name with +), argument ARG1
    call exit=0
  file -rw------- user:qubes: test.Reg+X +ARG1 qube-frontend qube-backend allow|
  parse: qrexec.exc.PolicySyntaxError: /var/tmp/scratch/main-policy/60-registered-arguments.policy:1: service 'test.Reg+X' contains invalid characters: ('+',)
######## fix
-- qube-backend -> qube-frontend, test.Reg-fix+test.Reg+X (a service name with +), argument ARG1
    call exit=1
  file: not written
  parse: policy loads
```

</details>

Fixes QubesOS/qubes-issues#11378

Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a container, with nothing checked by hand.
