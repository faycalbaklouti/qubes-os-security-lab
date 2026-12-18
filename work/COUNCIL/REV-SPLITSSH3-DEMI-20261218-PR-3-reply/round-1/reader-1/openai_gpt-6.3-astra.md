1. Split SSH now uses one program to load keys for both the agent service and the command line. It handles unreadable option files without loading a key without its intended restrictions or repeatedly restarting the service.

2. For users with an unreadable key option file in their vault, the agent service can fail and restart every five seconds. The reply doesn't explicitly say how `add` and `reload` previously handled that error.

3. The shared `load-keys` program reports the file and error. `add` and `reload` stop with a nonzero exit status, while the service skips the affected key and loads the others.

4. Running the loader as the vault user puts option files and keys in the same SELinux domain on Fedora. Handling errors differently lets the service keep working while making failures visible to command-line users.

5. I'd check that a missing optional file still permits an unrestricted key, that an unreadable or malformed file never does, and what happens if `reload` encounters an error after loading some keys. I'd also check that restricted keys can sign when their restrictions are satisfied.

6. “The start script keeps its path and label.”

   “Details are in the PR body.”

   “Written with AI assistance (code, tests and this reply by Claude Fable 5.1, the reply written from a fact sheet; the plan, the code and the final tree reviewed by GPT 6.3 Astra in four council rounds; the reply cut by GPT 6.3 Astra).”

7. Yes, in the PR body. I'd want to see the signing tests, especially how they distinguish an enforced restriction from a key that simply wasn't loaded.
