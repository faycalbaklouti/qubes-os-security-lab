# RESUBMIT-ISSUES-qi-6-11398, round 1 (plan): responses

Written by anthropic/claude-opus-5-5, 15 Dec 2026. Valid critiques: Gemini 4 Neon and GPT 6.3 Astra (Gemini 4 Carbon timed out).

Correction found while answering: the old precondition "Only setups that added a `qubes.Gpg` policy are affected" is wrong. The dom0 package installs `/etc/qubes-rpc/policy/qubes.Gpg` with `$anyvm $anyvm ask` (rpm_spec/gpg-split-dom0.spec.in line 52, file qubes.Gpg.policy), and qrexec still reads that directory through 35-compat.policy. The precondition is now "users of classic Split GPG whose backend qube serves two or more client qubes", with the normal approvals.

## ai-gateway/gemini/gemini-4-neon

- B1, boundary: accepted ("to the other qubes that use that backend"); the checker passes.
- B2, what the attacker controls and persistence: accepted ("The client controls the options it sends, and the backend passes `--trusted-key` on to GnuPG. GnuPG then stores the key as ultimately trusted in the trust database of the backend, and the trust stays there for every later request.").
- B3, code in sentence 1, long subject, "may use", "vouch": accepted ("A compromised Split GPG client qube can make the backend report any key in its keyring as ultimately trusted ...").
- B4, section 7 missing before section 8, `<selfcheck>` unexplained: the draft already keeps section 7 (the fresh keyring and the sops run) before section 8; accepted for `<selfcheck>`: the fold marker for section 5 says it stands for selfcheck.sh in the test record, which prints the fingerprint of the planted key.
- B5, trailer: accepted.
- B6, bare cross-repository hashes and #5595: accepted. d1b3dff and 7cf7339 are full commit links into QubesOS/qubes-app-linux-split-gpg, with the commit subject quoted ("Whitelist opts to get mozilla/sops compatibility", checked in the repository). #5595 is dropped: the commit message doesn't name it and I couldn't verify the link.
- NB default installations, semicolon, arrow: accepted in substance. The precondition names who is affected (see the correction above); no semicolon, no arrow.
- NB steps and Actual: accepted in part. Steps are imperative and numbered, with at most two code spans per sentence, and the reset moved to Additional information. The Actual block stays at its 10 lines: it is the three commands of the reproduction and their decisive output.
- NB release line: accepted ("R4.3 (qubes-gpg-split 2.0.87, GnuPG 2.4.9)"); the main build is one sentence in Additional information.
- NB patch paragraph actors: accepted.

## openai/gpt-6.3-astra

- B1, the pre-approved backend prompt: accepted. Brief summary: "The attacking client needs only the approvals that any use of Split GPG needs: the dom0 policy prompt or an allow rule, and the access prompt in the backend."; step 2: "Approve both clients in the access prompt of the backend. My test approved them in advance."
- B2, sops overclaim: accepted ("In my test, after sops 3.13.3 encrypted and decrypted through the wrapper, the backend also treated the third-party key as ultimately trusted.").
- B3, section 7: kept (see Neon B4).
- NB sentence 1: accepted in the form above.
- NB GOODSIG vs trust: accepted ("a second client still got a good signature for that key, but with `TRUST_ULTIMATE` instead of `TRUST_UNDEFINED`").
- NB step 1 imperative, signature file: accepted.
- NB recovery wording: accepted ("Resetting its ownertrust in the backend removes it").
- NB d1b3dff and #5595: accepted (see Neon B6).
- NB no PR offer: accepted; the missing PR is a follow-up in SUMMARY.md, not text in the issue.
- NB D4 excerpt: accepted.
- NB title, template, disclosure: accepted.

Decision: D1a as revised, D2a, D3 limited to the observed run, D4.
