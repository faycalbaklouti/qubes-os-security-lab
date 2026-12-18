1. Split SSH can load restricted keys without their restrictions when a Fedora vault starts. A compromised client qube that already has access to the agent can then use those keys without the safeguards the vault user chose.

2. Fedora vault users lose confirmation, destination and lifetime restrictions at service startup. On any template, users of `split-ssh add` and `split-ssh reload` can also lose restrictions if an existing option file is unreadable.

3. The service and both commands share a Python loader that reports invalid or unreadable option files and skips the affected keys. The commands stop at the first failure; the service logs it and continues. The service runs the loader as the vault user.

4. SELinux lets the service check that an option file exists but prevents it from reading the file. Running the loader in the domain that already reads the keys addresses that problem. Sharing the loader keeps the three entry points consistent. DemiMarie requested Python.

5. I’d check that a genuinely absent option file still permits an unrestricted key, that each restriction works after reboot, and that a failed reload cannot leave an earlier unrestricted copy of the key available. I’d also ask what consequences the unresolved SELinux labelling issue still has.

6. I would have skimmed these sentences:
   - “It controls only its own qube and sends sign requests through the forwarded socket.”
   - “DemiMarie requested an error here and a Python loader.”
   - “Both did the same when ssh-add failed.”
   - “The packages depend on python3.”
   - “Written with AI assistance: Claude Fable 5.1 wrote the code, the tests and this text (from a fact sheet) and ran every build and test shown here on Qubes OS 4.3.2, Claude Opus 5.5 did the reading and the SELinux analysis, GPT 6.3 Astra reviewed the plan, the code and the final tree in four rounds, Gemini 4 Neon cut and reviewed this text, and no step was checked by hand.”

7. Yes. I’d want to see whether the tests exercised all three restrictions through the forwarded socket after a real vault boot, and whether ordinary unrestricted keys still worked.
