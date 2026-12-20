# Council REV-712-MARMAREK-BODY, round 1 (prose, QubesOS/qubes-core-agent-linux), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r0.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 35 s |
| reader body-r0.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r0.md

Cut text: `/srv/lanes/council/REV-712-MARMAREK-BODY/round-1/cut-body-r0.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "On upgrade, for each key file below the ramfs, qubes-vm-core works in the keyring that pacman uses, wherever GPGDir points." WITH "On upgrade, qubes-vm-core uses pacman's configured keyring (GPGDir) for each key file below the ramfs."
- REPLACE "The repair finds the published key only by its file below the ramfs. It misses systems where that file was deleted or moved by hand." WITH "The repair relies on the key file below the ramfs, so it misses systems where someone deleted or moved it by hand."
- REPLACE "I tested makepkg builds of v4.3.48 without this commit, with the posted version (4.3.48-5) and with this revision (4.3.48-6) on Qubes OS 4.3.2. Each run used a fresh clone of the published archlinux 4.3.0-202608190001 template." WITH "On Qubes OS 4.3.2, I tested three makepkg builds of v4.3.48 on fresh clones of the published archlinux 4.3.0-202608190001 template: control, posted (4.3.48-5) and revised (4.3.48-6)."
- REPLACE "With the default GPGDir, the control build kept the key file and pacman installed the test package. This revision removed the key file, and pacman refused the package, also after a second upgrade, after a restart and in an app qube." WITH "With the default GPGDir, the control kept the key file and pacman installed the test package. This revision removed the file and pacman refused the package, even after a second upgrade, after a restart and in an app qube."
- REPLACE "With the keyring moved to /var/lib/pacman-gnupg through GPGDir, the posted version left the key trusted and the package installed, while this revision made pacman refuse it." WITH "With GPGDir set to /var/lib/pacman-gnupg, pacman still trusted the key and installed the package with the posted version but refused it with this revision."
- REPLACE "After a restart, upgrading everything except the X server packages held back by QubesOS/qubes-issues#11425 upgraded 311 packages (exit 0), the same as without the commit." WITH "After a restart, both builds upgraded 311 packages (exit 0), excluding the X server packages held back by QubesOS/qubes-issues#11425."

### Reader

1. This fixes a pacman trust problem in existing community Arch Linux templates. The published template contains a private master key, so someone controlling an update mirror can supply packages that pacman accepts as trusted.

2. An attacker can get a package installed as root in the template, affecting every qube based on it. Templates built since January 2021, their clones and standalone qubes are affected. The ramfs hides the private key in a running template but doesn't remove it from disk.

3. On upgrade, `qubes-vm-core` signs the installed keyrings' keys with another master key before removing the exposed key from pacman's keyring and the underlying root volume. It preserves manually added keys. If signing fails, it leaves the existing keys intact and retries on the next upgrade.

4. Existing installations need repair independently of the builder fix for new images. Signing first avoids breaking updates, and looking beneath the ramfs finds the exposed key without removing the running template's signing key. The repair misses systems where someone already moved or deleted the underlying file.

5. Which key does “that key exists only in the ramfs” refer to? I'd check that pacman still rejects packages signed with the exposed key after reboot, that legitimate updates and manually trusted keys still work, and that a failed repair can be retried safely. I'd also ask how users whose key file is already missing can repair their keyring.

6. I skimmed these sentences:

   > I showed this on Qubes OS 4.3.2 with the published template.

   > Pacman installed a package from a test repository signed with that key but refused it after the patched qubes-vm-core upgrade.

   > One line on stderr says so, and the next upgrade tries again.

   > Written with AI assistance: AI models found the bug, wrote the patch and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand (models: code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon).

7. Yes. This changes the trust root for package updates. I'd want to see whether the tests covered a reboot, legitimate package installation, a non-default `GPGDir` and recovery from a failed signing attempt.
