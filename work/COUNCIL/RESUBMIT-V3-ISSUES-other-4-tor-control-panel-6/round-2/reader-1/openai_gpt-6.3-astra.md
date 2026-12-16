1. The Tor Control Panel's privileged helper writes invalid configurations even when validation fails and reports success. It also warns about malicious Unicode on every save, including valid ASCII configurations.

2. Whonix-Gateway users can save a configuration that Tor refuses to load. They get a misleading Unicode warning even when saving a valid configuration, and the helper's exit status doesn't distinguish success from failure.

3. The linked proposal in #7 removes the unsupported `--` argument, stops before replacing the configuration if either check fails, and accepts only the exact `ClientTransportPlugin` lines the panel generates.

4. Removing `--` lets `unicode-show` run correctly. Exiting before `mv` preserves the previous configuration when validation fails. The reason for restricting plugin lines to exact matches is left to #7.

5. I'd check that both failure paths preserve the previous file, that the panel reports failed saves correctly, and that all supported transport configurations still work. I'd also ask whether the fix was tested with a normally installed package and its supported dependencies. The proof link is still `PROOF_URL`.

6. I would have skimmed these sentences:

   > Tested on 16 Dec in a throwaway qube on Qubes OS 4.3.2.

   > The same build gave identical results earlier on a Whonix-Gateway 18 clone with helper-scripts 3:55.8-1.

   > Written with AI assistance: AI models found the bug, ran the steps above and wrote this text; nobody re-ran the steps by hand.

7. There is no “Testing and verification” section. I'd open “Output of the steps” to check the exit statuses and file contents, particularly because the visible reproduction overwrites the invalid configuration with a valid one before showing a `tor --verify-config` command.
