`policy.RegisterArgument` appends a rule to `60-registered-arguments.policy` using the service name from the call's argument, and it doesn't check that name. If the name contains `+` or is empty, the line it writes is one the policy parser rejects. After that the policy doesn't load, and qrexec denies every call that needs it until someone fixes the file. This can only happen if a policy lets a qube register arguments for any service name. Under the documented `+u2f.Authenticate` rule, the line always parses.

With this change, the script formats the rule first and checks it with the parser's one-line check, `Rule.from_line()`. If the rule doesn't parse, the script refuses the registration with the parser's reason, the same way it refuses a duplicate, and writes nothing.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 on 16 December, with real qrexec calls from a test qube and both policy directories pointed at a scratch directory. Before the change, the 4.3.15 script and the one on `main` both wrote the line for a name with `+` and for an empty name, and the parser then rejected the file. With the change, the script refused both names, wrote nothing, and the policy still loaded. With the dom0 package built with the change, a normal registration still wrote the rule, the registered call ran, and registering the same argument again was still refused. I kept the bad line out of the machine's own policy, so I didn't see every call get denied; that part follows from the source. Full logs are on PROOF_URL.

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
