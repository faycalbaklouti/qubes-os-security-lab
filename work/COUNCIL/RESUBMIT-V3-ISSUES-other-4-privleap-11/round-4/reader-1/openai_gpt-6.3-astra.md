1. The configuration parser carries `StreamStdin` over from one action to the next. It also accepts duplicate `StreamStdin` keys within an action.

2. An administrator who enables stdin streaming for one action can unintentionally enable it for subsequent actions in the same file. The report doesn't say what consequences this has for users.

3. Not stated. The report describes the expected behavior but proposes no patch.

4. Not stated.

5. I'd check that each new action starts with the documented default, that explicit `false` still works, and that duplicate keys are rejected even when the first value is `false`.

6. “Written with AI assistance: AI models found the bug, ran the test on the built package and wrote this text; nobody re-ran the steps by hand.”

7. There's no “Testing and verification” section. I'd open the package-version fold to see the configuration and actual results for both reported behaviors.
