### Qubes OS release

R4.3 (community template `qubes-template-archlinux-4.3.0-202608190001`)

### Brief summary

An attacker who controls one of the template's update mirrors could [compromise the Arch Linux template and every qube based on it](https://github.com/QubesOS/qubes-builder-archlinux/blob/02f6d3b47785f9bb79a0ccab7f2cb507cc016f39/template_archlinux/arch-chroot-lite#L22-L24). The published template image contains the pacman master secret key, and pacman accepts packages signed with that key. All installations of one build share it, and anyone can copy it from the public template RPM. A system is affected only if it has a community Arch Linux template built since a [build change of January 2021](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd), or a clone or standalone made from one. This template isn't installed by default.

I tested the published R4.3 template on Qubes OS 4.3.2 with a local repository that requires signatures (`SigLevel = Required`). Pacman installed a package signed with the key copied from the RPM and rejected one signed with an unrelated key (trace below). I didn't run an attack from a mirror.

### Steps to reproduce

In a root terminal of the installed Arch Linux template:

1. `mkdir /mnt/r && mount --bind / /mnt/r`
2. `find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls`
3. `umount /mnt/r && rmdir /mnt/r`

The bind mount shows the files hidden beneath the ramfs at `private-keys-v1.d`.

### Expected behavior

Step 2 prints nothing. The [build script](https://github.com/QubesOS/qubes-builder-archlinux/blob/02f6d3b47785f9bb79a0ccab7f2cb507cc016f39/template_archlinux/arch-chroot-lite#L38-L41) says "this key must not be stored on the root volume".

### Actual behavior

Step 2 prints the key file:

```text
   130826      4 -rw-------   1 root     root         3789 Aug 19 00:07 /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d/88F86644797BFA44B3B740C4E0B2C31590A66331.key
```

### Additional information

QubesOS/qubes-builder-archlinux#83 keeps the key out of new template builds and explains the cause, a regression from [f077e5e](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd). QubesOS/qubes-core-agent-linux#712 removes the leaked key from installed templates, their clones and standalones, and rotates the pacman keyring when `qubes-vm-core` is upgraded.

The [manual workaround](https://github.com/QubesOS/qubes-issues/issues/11350#issuecomment-7547642774) in the first comment rebuilds the pacman keyring, so it also removes keys you added yourself. I ran the workaround without its final `pacman -Syu` and restarted the template. Step 2 then printed nothing. Pacman rejected the test repository because the leaked key was no longer in its keyring, and an official Arch package signature still verified.

I tested only the [R4.3 build on Qubes OS](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c328f77f5bc8573f246f78cc259cf38d57744343/proofs/QubesOS__qubes-issues__11350/README.md).

<details><summary>Log of the test: the published template, the workaround, and the template after a restart</summary>

This is the log linked below. I replaced the run's test name, which is part of its repository, package, file and folder names, with `test`, and dropped an unrelated host setting from the first line. The template had no network, so pacman couldn't reach the Qubes repository.

```text
@@FOLD@@
```

Full log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c328f77f5bc8573f246f78cc259cf38d57744343/proofs/QubesOS__qubes-issues__11350/run11350.log

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 and Gemini 4 Carbon, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
