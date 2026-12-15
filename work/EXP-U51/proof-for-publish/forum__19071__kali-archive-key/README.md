# Finding 08 (forum guide, tracker-only): the Kali template guide's key steps no longer give a template that can verify the Kali repository

**Guide:** "Creating a Kali Linux TemplateVM", <https://forum.qubes-os.org/t/19071>, rank 17 in the guides category by views (15,242 views on 14 Dec 2026), first post last edited 2023-08-15.
**Tested on:** a Linux host (Ubuntu host, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`), GnuPG `gpg`/`gpgv`, against the real Kali archive index `kali-rolling/InRelease` dated 2026-12-14 12:15 UTC. Not run inside Qubes: the result depends only on the key and the repository signature, not on the qube.

No security impact is claimed: apt refuses the unverifiable index, so nothing unsigned is installed. The risk is what a reader does next (a template that silently stops updating, or `[trusted=yes]` to make the error go away). Forum items are tracker-only; the user decides whether to post.

## What the guide says

Section "Get Kali Linux PGP key", step 1, in a disposable:

```
gpg --keyserver hkps://keys.openpgp.org --recv-key 44C6513A8E4FB3D30875F758ED444FF07D8D0BF6
gpg --list-keys --with-fingerprint 44C6513A8E4FB3D30875F758ED444FF07D8D0BF6
gpg --export --armor 44C6513A8E4FB3D30875F758ED444FF07D8D0BF6 > kali-key.asc
```

then copies `kali-key.asc` into the template and installs it as `/etc/apt/trusted.gpg.d/kali-key.gpg`.

## What happens today

| Step | Result |
|---|---|
| step 1 as written (`keys.openpgp.org`) | `gpg: key ED444FF07D8D0BF6: new key but contains no user ID - skipped`, then `gpg: WARNING: nothing exported`: `kali-key.asc` is empty (keys.openpgp.org publishes user IDs only when the key owner has confirmed the address) |
| the same key fetched from `keyserver.ubuntu.com` | imports `44C6 513A 8E4F B3D3 0875 F758 ED44 4FF0 7D8D 0BF6`, "Kali Linux Repository", expires 2027-02-04 |
| today's `kali-rolling/InRelease` checked with that key only (what apt does with the guide's keyring) | `using RSA key 827C8569F2518CC677FECA1AED65462EC8D5E4C5`, `Can't check signature: No public key`, gpgv exit 2 |
| the same index checked with Kali's current keyring (`archive.kali.org/archive-keyring.gpg`, sha1 `603374c1...dfc325`, the value Kali publishes) | `Good signature from "Kali Linux Archive Automatic Signing Key (2025)"`, exit 0 |

Kali switched the archive to a new signing key in April 2025 (<https://www.kali.org/blog/new-kali-archive-signing-key/>); the guide predates it, and no reply in the thread mentions it (the only key reply, post 4 from 2023, is about the earlier expiry).

## What the reader gives up, and whether the guide says so

The guide warns, correctly, that adding repositories extends trust to their providers and that the key must be checked against Kali's website. It also installs the key into `trusted.gpg.d`, where apt accepts it for every repository of the template, not only Kali's (`signed-by=` would limit it); in a template that is switched to Kali's repositories entirely, that difference is small. The new problem is the key itself: following the steps today yields either an empty key file or a key that cannot verify the archive.

## Suggested correction for the guide

Download Kali's current keyring in the disposable (`curl -O https://archive.kali.org/archive-keyring.gpg`), check its SHA-1 against Kali's announcement, check that `gpg --show-keys archive-keyring.gpg` lists `827C 8569 F251 8CC6 77FE CA1A ED65 462E C8D5 E4C5`, copy it to the template as `/usr/share/keyrings/kali-archive-keyring.gpg`, and reference it with `signed-by=` in the Kali sources line.

## Evidence

Commands and verbatim output: `logs/kali-key-check.log` (two runs on a Linux host; the first run also showed that `curl` without `-L` gets a redirect from `http.kali.org`, so its gpgv lines are not used).

---

Lab host names, internal paths and test-qube names in this folder were replaced with neutral ones (`test-...`, `<workdir>`, `other-lab-qube`); nothing else in the logs was changed.
