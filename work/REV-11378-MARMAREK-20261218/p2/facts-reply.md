# Fact sheet: reply on QubesOS/qubes-issues#11378

Thread: our issue says qrexec refuses calls after a qube registers an argument for a service name containing '+'. It
needs a rule allowing policy.RegisterArgument for any service; registration is off by default. Our fix PR is
QubesOS/qubes-core-qrexec#262.

What marmarek wrote (18 Dec, the only comment on the issue): "While this sounds like a bug, this: > 4\. 'policy.RegisterArgument * backend @anyvm allow target=dom0' is really a bad idea, as it allows granting access to any service, include qubes.VMShell and similar."

Facts for the reply (all on the proof page linked as PROOF_URL):
- We agree the wildcard rule is a bad idea.
- Live check on 18 Dec, Qubes OS 4.3.2 on bare metal, qubes-core-qrexec-dom0 4.3.15. With only the one-service rule
  `policy.RegisterArgument +test.Service backend @anyvm allow target=dom0`, registering an argument for `test.Service`
  was allowed, and registering one for `test.Service+x` got "Request refused" (denied by the default policy). Nothing was
  written for it, and `qubes.GetDate` from the backend still worked.
- So the bug only happens with the wildcard rule (a rule that matches any argument). Only the qube that the wildcard rule
  already trusts can trigger it.
- Because of that, we lowered our tag from [bug:mid] to [bug:low] in the title of this issue and of
  QubesOS/qubes-core-qrexec#262. (The retags are posted just before this reply.)
- Proof link placeholder: write PROOF_URL exactly where the link goes (for example as the target of "proof page").

Must not: ask for any label change, propose closing or merging #262, argue, repeat or quote his comment, explain Qubes
basics, or use headings or lists.

Length: two to four short sentences, plain prose.

Last line, exactly in this form: Written with AI assistance (live check run by Claude Opus 5.5, reply drafted by WRITER_MODEL, checked by GPT 6.3 Astra).
Leave the token WRITER_MODEL as is; it is filled with the model that wrote the reply.
