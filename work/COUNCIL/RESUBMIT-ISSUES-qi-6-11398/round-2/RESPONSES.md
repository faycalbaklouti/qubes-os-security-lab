# RESUBMIT-ISSUES-qi-6-11398, round 2 (prose): responses

Written by anthropic/claude-opus-5-5, 15 Dec 2026. Round 2 was incomplete: only GPT 6.3 Astra answered (0 blocking points); Gemini 4 Neon and Gemini 4 Carbon timed out. Its non-blocking points are applied; round 3 checks the text.

## openai/gpt-6.3-astra

- NB two conditions in one sentence: accepted ("The key must already be in the keyring of the backend. This doesn't affect `qubes.Gpg2`.").
- NB "only the approvals that any use of Split GPG needs" generalizes: accepted ("The attacking client needs a dom0 policy that lets it call the backend, through a prompt or an allow rule, and approval in the access prompt of the backend."). The shared-backend precondition stays.
- NB package version repeated: accepted ("I reproduced this between two client qubes on Qubes OS 4.3.2, also with a build of main (7cf7339)."); the main build moved next to the reproduction.
- NB step 4 and the placeholders: accepted ("In `client-a`, run ... with the fingerprint of the third party's key in place of `<third-party-fpr>`."; the reset example says "with the fingerprint in place of `<fpr>`").
- NB the Actual block repeats the commands: accepted. Actual shows only the two `GOODSIG` lines with their trust lines, with `[...]` for the step in between; the commands stay in Steps and the fold.
- NB "Resetting its ownertrust ... removes it": accepted ("Resetting the ownertrust of the key in the backend restores `TRUST_UNDEFINED`").
- NB the sops sentence and the main-build sentence: accepted ("Split GPG allowed the option for sops compatibility in d1b3dff (...). sops sends it through `qubes-gpg-client-wrapper`. In my test, ..."); the main build is in the summary.
- NB "With it" and bare URLs: accepted ("The patched backend refuses the option even from an unpatched client."; Markdown links "tested patch" and "test record").
- NB the `[...]` between sections 6 and 7: accepted. Lines 71-73 of the log (the corrected self-check printing nothing after the clean-up) are now included, so sections 6 to 8 are one continuous excerpt; the section-5 marker explains what the self-check is.
- NB Carbon credited: accepted; the line names GPT 6.3 Astra and Gemini 4 Neon, the critics with completed reviews of this item.
