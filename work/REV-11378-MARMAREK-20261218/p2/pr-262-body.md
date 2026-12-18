If a bad registration prevents the policy from loading, qrexec denies every call that needs it until someone fixes the file. `policy.RegisterArgument` appends a rule to `60-registered-arguments.policy` without checking the service name from the call's argument. The parser rejects the rule if the name contains `+` or is empty. This requires a policy that lets a qube register arguments for any service name. Under the documented `+u2f.Authenticate` rule, the line always parses.

The script now checks the formatted rule with `Rule.from_line()`. On a parse error, it refuses registration as it would a duplicate, reports the parser's reason and writes nothing.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 on 16 December, with real qrexec calls from a test qube and both policy directories pointed at a scratch directory. 4.3.15 and `main` wrote rules for empty names and names containing `+`, but the parser rejected the file. The fixed script refused both names, wrote nothing and left the policy loadable. With the patched dom0 package, a normal registration wrote the rule, the registered call ran and duplicate registration was refused. I kept the bad line out of the live policy, so the denial of all affected calls follows from the source, not the run (full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-core-qrexec__262-v3/README.md).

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

Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a container, with nothing checked by hand (models: code and text by Claude Opus 5.5; review by Claude Opus 5.5, Claude Fable 5.2, Gemini 4 Carbon, Gemini 4 Neon and GPT 6.3 Astra).
