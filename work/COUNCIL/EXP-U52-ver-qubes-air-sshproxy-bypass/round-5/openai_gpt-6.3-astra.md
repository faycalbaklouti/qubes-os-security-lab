BLOCKING: none

NON-BLOCKING:
- W9/T7: “The test also called `qubes.VMRootShell` on another RemoteVM directly” suggests the call was addressed to the RemoteVM. The run 1 trace identifies the relay as the destination. | Replace with “The second direct call also reached the SSH stub. It named a different RemoteVM and `qubes.VMRootShell`.”
- W7/T3: “Both calls then match the deny on line 71 of the original file.” Three other calls intervene between “both” and its antecedent. | Replace with “Both direct calls then match the deny on line 71 of the original file.”
- T7: “On the shipped file, the policy parser of qrexec 4.3.15 allows both direct calls.” The offline check and live test used different tags for the second RemoteVM (`check-policy-decisions.txt`, `proof-index.md`). | Add “The offline check tagged both RemoteVMs `remote-zone`; the live test tagged only the first.”
- Title and priority | Keep `Security:` despite the checker warning. The repository's twelve issues use topic prefixes, including four outside reports with that prefix. Keep `[sec:low]` given the limited installation scope and the local effect. `SECURITY-WRITING.md` §§2–4 supports stating those limits explicitly. ([github.com](https://github.com/slchris/qubes-air/issues))
- Opening, expected behaviour and evidence | Keep the compromised qube as the subject, the installation restriction, the linked authorization statement and the distinction between a policy decision and an observed prompt. Keep the SSH stub limitation visible. Omit claims about remote execution and untested services. This follows `ISSUES.md` §§4, 7 and `SECURITY-WRITING.md` §4.
- Structure and verification | Keep plain paragraphs, one visible example, the versions and setup, three collapsed runs and the separate proof link. The folds preserve the comparison without obscuring the result. Keep the source references, the distinction between the incorrect assumption and the separate wording issue on line 70, and the two documentation references. `PRS.md` §2.3 and `DOCS.md` §§1–4 support concise prose and precise references.
- Publication and disclosure | Keep the companion report separate, with its own link. Retain the required model line despite S6. The two substitutions and final link and style checks belong to the posting judge under `POSTING.md` §§1–2.

CHOICE: File the SSH issue separately and ask whether the maintainer intends to retain the transport. The repository's [security controls document](https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/docs/security-controls.md?plain=1#L641) leaves that decision open. A conditional correction is preferable to presuming continued support or proposing removal of the entire transport.

VERDICT: ready after the non-blocking changes
