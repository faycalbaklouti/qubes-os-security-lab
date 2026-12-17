1. This PR switches Gentoo stage3 and Portage snapshot verification to `sqv` using current release keys. It depends on a builderv2 PR that installs `sqv` in the build executors.

2. The bundled Gentoo release keys from 2020 have expired. The reply doesn't say which builds fail or who is affected.

3. It uses `sqv` with current Gentoo release keys for stage3 and the Portage snapshot. Binary host verification stays on `gpg`.

4. Fedora's default `sqv` policy rejects the binary host key's SHA-1 self-signatures. Why switch the other two checks to `sqv` rather than update the keys alone is not stated.

5. I'd ask for the actual builderv2 PR link in place of `BUILDERV2_PR_URL`, confirm that it merged, and check how the current release keys are authenticated. I'd also want to see successful builds and rejection of invalid signatures on both executor types.

6. “Written with AI assistance (reply drafted by Claude Opus 5.5; code, tests and proof by Claude Opus 5.5; plan, patch and shape reviews by GPT 6.3 Astra and Gemini 4 Neon).”

7. Yes, if available. I'd want to see the verification results, especially for the binary host exception. There's no “Testing and verification” section in this reply.
