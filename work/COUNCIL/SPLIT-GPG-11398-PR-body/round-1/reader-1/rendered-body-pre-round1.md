A compromised Split GPG client qube can make the backend ultimately trust any key in its keyring for all other clients. The client controls the gpg options it sends, and `--trusted-key <key>` is enough. GnuPG stores that key as ultimately trusted in the backend's trust database, and the trust stays after the request. On Qubes OS 4.3.2, one key listing by client A changed client B's result for a signature made with that key from TRUST_UNDEFINED to TRUST_ULTIMATE. This requires a user-added qubes.Gpg policy allowing two or more qubes to share the backend and a key already in its keyring.

`--trusted-key` has been allowed since d1b3dff, for sops. With it removed from the allow-list, the backend refuses it with "Forbidden option: --trusted-key", also when an old client sends it. The client refuses it too, because both use the same table.

 sops always passes `--trusted-key` when encrypting through gpg, so encryption through qubes-gpg-client-wrapper fails as soon as either side updates. Decryption still works, including for previously encrypted files.

Keys marked ultimately trusted by earlier requests stay that way after the update until the user resets them in the backend as the issue describes. On main, every sops encryption through the wrapper leaves its recipients ultimately trusted in the backend, with no attacker involved.

Should the wrapper keep sops encryption working? The wrapper could substitute `--always-trust` for `--trusted-key` on encryption. But `--always-trust` skips validity checks for all recipients in that request, while `--trusted-key` names just one key. Alternatively, the wrapper could substitute it only if the named key is the sole recipient and refuse all other such requests. Neither is in this PR.

[collapsed: Testing and verification]

[collapsed: Before: main's build in all three qubes]

[collapsed: After: this branch in all three qubes (qubes-gpg-client-stock is main's client binary)]

[collapsed: sops across the update, one backend keyring (stock is main)]

[collapsed: Integration tests]

Fixes QubesOS/qubes-issues#11398

Written with AI assistance: Claude Opus 5.5 wrote the fix, the test and this text and ran the tests, GPT 6.3 Astra reviewed them, and no person checked them by hand.
