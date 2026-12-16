# Facts for QubesOS/qubes-issues#11398 (body rewrite)

Title (new, no `component:` prefix; same kind and priority): A Split GPG client can make the backend trust any key in its keyring for all clients [sec:low]

- What breaks: classic Split GPG (`qubes.Gpg`) lets a client pass `--trusted-key KEYID`. GnuPG then stores that key as ultimately trusted in the backend's trustdb.gpg, and it stays there. Every later `--verify` from any client of that backend reports TRUST_ULTIMATE for signatures made with that key.
- Security grounds (kind sec, priority low): attacker = a compromised client qube that the dom0 policy allows to call `qubes.Gpg` on a backend. What they control: the GnuPG options the client sends. Boundary: from that client into the backend's trust database, which other clients rely on; the backend then vouches for a key towards other client qubes. Precondition: classic Split GPG with a user-added `qubes.Gpg` policy and more than one client of the same backend; the key must already be in the backend's keyring. `qubes.Gpg2` (split-gpg2) is not affected. What was shown: between real qubes on Qubes OS 4.3.2 on real hardware, client B's `--verify` of a third party's signature went from TRUST_UNDEFINED to TRUST_ULTIMATE after client A's `--trusted-key` request.
- Release: Qubes OS 4.3.2, qubes-gpg-split 2.0.87 (fedora-44-xfce template, GnuPG 2.4.9). Also reproduced with a build of main (7cf7339, 2.0.89).
- Steps:
  1. Backend qube `vault` with its own key and a third party's public key imported, no trust set. dom0 policy: `qubes.Gpg * client-a @default allow target=vault` and the same for `client-b`.
  2. In `client-b`: `qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc` prints `TRUST_UNDEFINED`.
  3. In `client-a`: `qubes-gpg-client --trusted-key <third-party-fpr> -k`
  4. In `client-b`, run step 2 again.
- Expected: `TRUST_UNDEFINED` in step 4, as in step 2.
- Actual: `TRUST_ULTIMATE` in step 4. Decisive lines from the run with the shipped 2.0.87:
```
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'
[GNUPG:] GOODSIG 69352036C6DF41CB Third Party <third@e2e.test>
[GNUPG:] TRUST_UNDEFINED 0 pgp
$ [client A] qubes-gpg-client --trusted-key 4235EAD2B9603E826202F6EC69352036C6DF41CB -k >/dev/null; echo $?
gpg: key 69352036C6DF41CB marked as ultimately trusted
exit 0
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'
[GNUPG:] GOODSIG 69352036C6DF41CB Third Party <third@e2e.test>
[GNUPG:] TRUST_ULTIMATE 0 pgp
```
- Persistence (observed): it survives `gpg --update-trustdb` and `gpg --check-trustdb` in the backend, and the key is missing from `gpg --export-ownertrust`. It goes away only when the owner resets that key's ownertrust, for example `echo <fpr>:2: | gpg --import-ownertrust` (workaround / clean-up).
- Why the option is allowed: sops gets `--trusted-key` through `qubes-gpg-client-wrapper` (commit d1b3dff, QubesOS/qubes-issues#5595). Side effect observed in the run: every sops run through the wrapper also leaves its recipients ultimately trusted in the backend.
- Fix: there is no PR. A tested patch is in our tracker: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4d2d04ed392a8d3df8d9d85b4969076a5cfca147/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/patch/0001-Disallow-trusted-key.patch. It removes `--trusted-key` from the allowed options, and the wrapper sends `--always-trust` in its place. With it, the request above is refused (`Forbidden option: --trusted-key`) even from an unpatched client, and sops 3.13.3 still encrypts and decrypts through the wrapper without leaving trust behind. Replacing `--trusted-key` with `--always-trust` in the wrapper is a design choice the maintainers should decide, so the text may end with one direct question asking whether this approach is acceptable as a PR. No offers ("I can..."), no "let me know".
- Proof page (logs, scripts, same run on main, model for each step): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4d2d04ed392a8d3df8d9d85b4969076a5cfca147/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md
- Comment on the thread: DemiMarie wrote "That is so wierd. gpg making this persistant is… odd." It quotes no sentence of the body and disputes nothing.
- Disclosure sentence facts: an AI agent ran the test between real qubes and wrote this text; nothing was checked by hand by a person.

Format: QubesOS/qubes-issues, an edit in place of our own open issue. Use the six template headings exactly, nothing else: ### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information. Expected and Actual are observations, one line each plus the decisive output lines. Additional information points (cause, fix link, proof, workaround, limitation), it doesn't narrate. At most one <details> fold with the decisive lines of the observed trace; full logs stay on the proof page. No mentions (the issue is already open). No lab host or lab qube names, no lane or audit IDs, no model names except in the last line. The body ends with exactly one line of the form `Written with AI assistance: <what the AI did and what was checked by hand>.` and has no other model line; the proof page lists the model for each step.
