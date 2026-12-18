1. Split SSH now uses one Python program to load keys for the agent service and both command-line operations. It handles unreadable option files differently during service startup and interactive use. The Fedora labelling issue remains partly open.

2. A bad option file can leave the vault’s agent service restarting every five seconds. What the commands previously did with unreadable options, and what that meant for users relying on key restrictions, is not stated.

3. `load-keys` reports the offending file and skips its key. `add` and `reload` stop with a non-zero exit status, while the service continues loading other keys. On Fedora, the same SELinux domain now reads the keys and their options.

4. Continuing at startup keeps the other keys available and avoids the restart loop. Why the commands stop instead, and why the start script’s label remains unchanged, is not stated.

5. I’d check whether a failed `add` can leave an unrestricted copy of the affected key in an already populated agent. I’d also ask what remains broken on Fedora despite the clean boot test, and whether the labelling fix can safely land separately.

6. I skimmed:
   - “All 11 repository tests pass on both.”
   - “Written with AI assistance (code, tests and this reply by Claude Fable 5.1, the reply written from a fact sheet; the plan, the code and the final tree reviewed by GPT 6.3 Astra in four council rounds; the reply cut by GPT 6.3 Astra).”

7. There’s no “Testing and verification” section to open. The results are already visible. I’d open one if it showed what happens when `add` fails with keys already loaded.
