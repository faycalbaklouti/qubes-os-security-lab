# Facts for QubesOS/qubes-issues#11398 (placement: V visible, F fold, P proof only, X drop)

Title kept: `split-gpg: a client can make the backend trust any key in its keyring, for all clients [sec:low]` (tag set by the 12 Dec title-suffix pass, `[bug:low]` -> `[sec:low]`; no change in SEC-KIND-XFAM/final).
Labels: P: minor, needs diagnosis, C: split-gpg1, affects-4.3. One comment, DemiMarie 14 Dec: "That is so wierd.  gpg making this persistant is… odd." (no quote of the body). No PR; a tested patch is in the proof folder.

Security grounds:
1. V Attacker and control: a compromised client qube that the dom0 policy lets call classic Split GPG (`qubes.Gpg`) on a backend qube; it controls the options it sends, and the backend's filter lets `--trusted-key` through.
2. V Boundary: what the backend tells other client qubes. GnuPG stores the key as ultimately trusted in the backend's `trustdb.gpg`, so every later `--verify` from any client of that backend reports `TRUST_ULTIMATE` for that key's signatures.
3. V Precondition and how common: only setups with a `qubes.Gpg` policy that lets two or more clients use one backend (the policy is added by the user); the key must already be in the backend's keyring; `qubes.Gpg2` (split-gpg2) is not affected.
4. V Shown: between real qubes on Qubes OS 4.3.2 (real hardware), qubes-gpg-split 2.0.87 as shipped, GnuPG 2.4.9: client B's verification went from `TRUST_UNDEFINED` to `TRUST_ULTIMATE` after client A sent `--trusted-key <fpr> -k`; also with a build of main 7cf7339 (2.0.89).
5. V Persistence and recovery: survives `gpg --update-trustdb` and `--check-trustdb`; the key is missing from `gpg --export-ownertrust`; resetting its ownertrust (`echo <fpr>:2: | gpg --import-ownertrust`) removes it.
6. V Side effect in normal use: sops gets `--trusted-key` through `qubes-gpg-client-wrapper`, which is why the option was allowed (d1b3dff, #5595); every sops run through the wrapper leaves its recipients ultimately trusted in the backend (run, section 8).
7. V Steps 1-4, Expected, Actual: as in the current body (run as written, proof Result table).
8. V Tested patch (proof folder, `patch/0001-Disallow-trusted-key.patch`): removes `--trusted-key` from the allowed options, the wrapper sends `--always-trust` instead; with it the backend refuses the option also from an unpatched client, and sops 3.13.3 still encrypts and decrypts through the wrapper without leaving trust behind.
9. F The shipped 2.0.87 run, sections 1 to 4, 6 and 8, as an excerpt that starts at section 1 (the version header with the lab qube names is not shown); `<selfcheck>` stays the placeholder it already is.
10. X "I can open it as a PR if you want this approach." (offer, T4), the two patched folds (proof page), the self-check notes, section 9 (sops calling the client directly fails with every version).

Model line: attribution.json says finding unknown, verification Gemini 4 Carbon, review unknown, text Claude Opus 5.5 (original by the K1a-sub session). New body: Claude Opus 5.5.
