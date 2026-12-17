1. This narrows the PR to verifying Gentoo stage3 archives with `gpg`. It uses the same detached signature approach as the Portage snapshot.

2. Not stated. The reply says the current check parses `.DIGESTS`, but doesn't explain what goes wrong or who is affected.

3. It replaces `.DIGESTS` parsing with detached signature verification using `gpg`. The HTTPS default and two other changes are out of scope.

4. The builder already uses `gpg` for the Portage snapshot. Switching to `sqv` would require updating the Gentoo keys and adding a package to the executor images.

5. I'd check that the signature covers the exact archive being extracted, that the existing keys work, and that verification failures stop the build. What were the other two items?

6. “Written with AI assistance (reply drafted by Claude Fable 5.1 and cut by GPT 6.3 Astra, gpg change and tests by Claude Opus 5.5, an earlier version reviewed by Gemini 4 Neon and the final gpg version by GPT 6.3 Astra).”

7. Yes, but there's no “Testing and verification” section in this reply. I'd look for it in the PR description to see whether a valid stage3 archive passes and a modified one fails.
