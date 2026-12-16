1. The configuration parser lets one action’s `StreamStdin` setting carry over to the next action. It also accepts duplicate settings within an action.

2. An action that omits `StreamStdin` can unexpectedly inherit `true` from the preceding action in the same file. Who is affected and what happens at runtime are not stated.

3. Not stated. The report describes the expected behavior, but no proposed change.

4. Not stated.

5. I’d check that an action with no `StreamStdin` uses the default regardless of the preceding action’s setting, that explicit `false` works, and that duplicate keys are rejected even when their values agree.

6. “Written with AI assistance: AI models found the bug, ran the test on the built package and wrote this text; nobody re-ran the steps by hand.”

7. There’s no “Testing and verification” section. I’d open the package version fold to see the configuration that reproduces both problems and the actual parser output.
