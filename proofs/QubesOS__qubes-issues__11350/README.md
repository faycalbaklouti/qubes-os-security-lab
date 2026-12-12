# qubes-issues#11350: pacman master secret key in the published Arch Linux template, re-run 2026-12-12

Issue: https://github.com/QubesOS/qubes-issues/issues/11350 (build fix: QubesOS/qubes-builder-archlinux#83).

The published R4.3 template `qubes-template-archlinux-4.3.0-202608190001` was installed with `qvm-template` on a
bare-metal Qubes OS 4.3.2 machine and checked from inside the running template. Its disk holds the pacman master
secret key, the same key that anyone can copy out of the public RPM, and pacman in the template installs a package
signed with that copied key. After the re-key commands from the issue's first comment and a template restart, the
key is gone from disk and the same package is refused.

| Check, as root in the `archlinux` TemplateVM | template as published | after the re-key commands + restart |
|---|---|---|
| issue's check: `find <bind mount of />/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls` | one 3789-byte `88F86644797BFA44B3B740C4E0B2C31590A66331.key` | no output (dir mode `0`, `+i`) |
| `pacman-key --finger pacman@localhost` | `3FF9 24EE A035 1AFC 5418 560C 1EFE B636 D533 71BA` (same key as in the RPM) | new key `3EC7 822B ...`, created at re-key |
| `pacman -S` from a local repo (`SigLevel = Required`) signed with the key copied out of the RPM | installed (`rc=0`) | refused: `key "3FF9...71BA" is unknown`, `database 'tr2a' is not valid` |
| package signed with an unrelated key (control) | refused: `required key missing from keyring` | refused |
| regression: `pacman-key --verify` of the official Arch `which-2.25-1` package | `Good signature` | `Good signature` |
| keyring: public keys / Qubes repository key | 183 / `[  full  ]` | 183 / `[  full  ]` |

Key lines (`run11350.log`):

```text
# template as published
$ find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls
   130826      4 -rw-------   1 root     root         3789 Aug 19 00:07 /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d/88F86644797BFA44B3B740C4E0B2C31590A66331.key
$ pacman --config /etc/pacman-tr2a.conf -S --noconfirm tr2a-leaked-key-test
installing tr2a-leaked-key-test...
rc=0
# after the re-key commands and a restart
$ find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls
$ pacman --config /etc/pacman-tr2a.conf -S --noconfirm tr2a-leaked-key-test
error: database 'tr2a' is not valid (invalid or corrupted database (PGP signature))
rc=1
```

## How it was run

- Machine: bare-metal Qubes OS 4.3.2 (dom0 kernel 6.18.64-1.qubes.fc41, Xen 4.19.6, KSM off). Template package:
  `qubes-template-archlinux-4.3.0-202608190001.noarch.rpm` (sha256 `f3445c1c...04ef6aa`), `rpm -K`: digests and
  signatures OK, installed with `qvm-template install --keyring=/etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-templates-community`.
  In the template: `pacman 7.1.0.r9.g54d9411-2`, `gnupg 2.4.9-3`, `archlinux-keyring 20260727-1`, `qubes-vm-core 4.3.47-1`.
  The template had no network (`netvm` empty), so `pacman -Sy` also reports that the Qubes repository could not be
  reached; the local `tr2a` repository syncs.
- Attacker side, on another machine with only the public RPM: `rpm2cpio | cpio`, `cat root.img.part.* | tar -xS`,
  read-only loop mount of the root partition, copy of `/etc/pacman.d/gnupg` (it holds the secret key; the copy was
  deleted after signing). `mkrepo.sh` (in an `archlinux:latest` container, log `mkrepo.log`) builds two dummy packages
  (`tr2a-leaked-key-test` and `tr2a-unrelated-key-test`, each only writes one file under `/usr/share/tr2a/`), signs
  the first one and the repository database with the copied key and the second one with a freshly generated unrelated
  key. Hashes: `repo-files.sha256`.
- In the template: `arch-in-template.sh before`, then `rekey.sh` (the commands from the issue's first comment,
  verbatim, without the final `pacman -Syu`), `qvm-shutdown --wait archlinux; qvm-start archlinux`, then
  `arch-in-template.sh after`. Driver: `run11350.sh`, full output `run11350.log`.
- Cleanup: the template, the test files and the copied keyring were removed after the run.

## Not covered

- Only the R4.3 build `202608190001` was installed and booted. Other builds were checked from their unpacked images
  only.
- `pacman -Syu` after re-keying (no network in this test), and AppVMs based on the template.
- The fix in QubesOS/qubes-builder-archlinux#83 has its own record (template build); a template built with it was
  not installed here.
