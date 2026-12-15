# qubes-issues#11350: the published Arch Linux template holds the pacman master secret key

The disk of the published Arch Linux template holds the secret half of the pacman master key, and anyone can copy that key out of the public template RPM. So an attacker who controls an update mirror of the template can offer packages that pacman accepts. Such a package could compromise the template and affect the qubes based on it. This run shows the step that makes this possible: pacman in the published template installed a package signed with the copied key, from a local test repository that stood in for the mirror.

After the re-key commands from the issue's first comment and a restart of the template, the key is gone from disk and the same package is refused. A system is affected only if it has the community Arch Linux template, or a clone or standalone made from it. The run was on Qubes OS 4.3.2 on physical hardware, on 12 December 2026. The full output is [`run11350.log`](run11350.log).

Issue: [QubesOS/qubes-issues#11350](https://github.com/QubesOS/qubes-issues/issues/11350). Two pull requests belong to it:

- [QubesOS/qubes-builder-archlinux#83](https://github.com/QubesOS/qubes-builder-archlinux/pull/83) keeps the key out of newly built templates. Its test is in [its own record](../QubesOS__qubes-builder-archlinux__83/README.md).
- [QubesOS/qubes-core-agent-linux#712](https://github.com/QubesOS/qubes-core-agent-linux/pull/712) removes the key from installed templates on upgrade. Its test is in [its own record](../QubesOS__qubes-core-agent-linux__712/README.md).

## Result

The template is the published R4.3 build `qubes-template-archlinux-4.3.0-202608190001`, installed with `qvm-template`. All checks ran as root in the `archlinux` template. "Before" is the template as published. "After" is after the re-key commands and a restart.

| Check | Before | After |
|---|---|---|
| secret key file on disk | one file of 3789 bytes | none |
| master key of pacman | the key from the RPM | a new key |
| package signed with the copied key | installed | refused |
| package signed with an unrelated key (control) | refused | refused |
| official Arch package | `Good signature` | `Good signature` |
| public keys / Qubes repository key | 183 / `[  full  ]` | 183 / `[  full  ]` |

- The check from the issue is `find <bind mount of />/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls`. As published it finds one 3789-byte `88F86644797BFA44B3B740C4E0B2C31590A66331.key`. Afterwards it prints nothing, and the directory has mode `0` and `+i`.
- `pacman-key --finger pacman@localhost` gives `3FF9 24EE A035 1AFC 5418 560C 1EFE B636 D533 71BA`, the same key as in the RPM. Afterwards it gives a new key, `3EC7 822B ...`, created at the re-key.
- The package comes from a local repository with `SigLevel = Required`. The package is signed with the key copied out of the RPM. `pacman -S` installs it (`rc=0`). Afterwards pacman refuses it: `key "3FF9...71BA" is unknown` and `database 'tr2a' is not valid`.
- The control package is refused both times. As published the message is `required key missing from keyring`.
- The regression check is `pacman-key --verify` on the official Arch package `which-2.25-1`.

Key lines of `run11350.log`:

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

The template:

- The package is `qubes-template-archlinux-4.3.0-202608190001.noarch.rpm`, sha256 `f3445c1c...04ef6aa`. `rpm -K` reports digests and signatures OK.
- It was installed with `qvm-template install --keyring=/etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-templates-community`.
- In the template: `pacman 7.1.0.r9.g54d9411-2` and `gnupg 2.4.9-3`.
- Also in the template: `archlinux-keyring 20260727-1` and `qubes-vm-core 4.3.47-1`.
- The template had no network (`netvm` empty). So `pacman -Sy` also reports that the Qubes repository could not be reached. The local `tr2a` repository syncs.

The attacker side, on another machine with only the public RPM:

1. Unpack the RPM with `rpm2cpio | cpio`, then `cat root.img.part.* | tar -xS`.
2. Mount the root partition read-only through a loop device and copy `/etc/pacman.d/gnupg`. It holds the secret key. The copy was deleted after signing.
3. [`mkrepo.sh`](mkrepo.sh) builds two dummy packages in an `archlinux:latest` container. They are `tr2a-leaked-key-test` and `tr2a-unrelated-key-test`. Each only writes one file under `/usr/share/tr2a/`. The log is [`mkrepo.log`](mkrepo.log).
4. The first package and the repository database are signed with the copied key. The second package is signed with a freshly generated, unrelated key. The hashes are in [`repo-files.sha256`](repo-files.sha256).

The test repository stands in for a mirror that the attacker controls.

The test sequence, run from dom0 by the driver:

1. In the template: `arch-in-template.sh before`.
2. In the template: [`rekey.sh`](rekey.sh), the commands from the issue's first comment, unchanged, without the final `pacman -Syu`.
3. In dom0: `qvm-shutdown --wait archlinux; qvm-start archlinux`.
4. In the template: `arch-in-template.sh after`.

The driver is [`run11350.sh`](run11350.sh). The template, the test files and the copied keyring were removed after the run.

## Environment

- Qubes OS 4.3.2 on physical hardware, with dom0 kernel 6.18.64-1.qubes.fc41 and Xen 4.19.6.
- KSM was off. Nothing in this test depends on timing or memory accounting.

## Files

- [`run11350.log`](run11350.log) and [`run11350.sh`](run11350.sh): the full output and the driver.
- [`arch-in-template.sh`](arch-in-template.sh): the checks that run in the template.
- [`rekey.sh`](rekey.sh): the re-key commands.
- [`mkrepo.sh`](mkrepo.sh) and [`mkrepo.log`](mkrepo.log): the build of the test repository.
- [`repo-files.sha256`](repo-files.sha256): the hashes of the repository files.
- [`install.log`](install.log): the installation of the template.

## Not covered

- Only the R4.3 build `202608190001` was installed and booted. Other builds were checked from their unpacked images only.
- `pacman -Syu` after re-keying, because this test had no network.
- App qubes based on the template.
- A template built with QubesOS/qubes-builder-archlinux#83. That fix has its own record, of a template build, and such a template was not installed here.

Models used: tests by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
