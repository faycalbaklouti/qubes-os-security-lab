# Council RV3CAL-712-PROSE, round 2 (prose, QubesOS/qubes-core-agent-linux), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r2.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 40 s |
| reader body-r2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r2.md

Cut text: `/srv/lanes/council/RV3CAL-712-PROSE/round-2/cut-body-r2.md` (10 cuts applied, 0 not found in the text).

### Cuts

- DELETE "I showed this on Qubes OS 4.3.2 with the published template."
- REPLACE "Pacman installed a package from a test repository signed with the key from the public template package. It refused the same package after the patched qubes-vm-core upgrade." WITH "Pacman installed a package from a test repository signed with that key but refused the same package after the patched qubes-vm-core upgrade."
- REPLACE "On upgrade, qubes-vm-core signs the keys of the installed keyrings for each key file it finds below the ramfs. The signing master key exists only in the ramfs." WITH "On upgrade, for each key file below the ramfs, qubes-vm-core signs the installed keyrings' keys with a master key held only in the ramfs."
- REPLACE "Keys added by hand in a running template stay valid because the repair keeps the master key that signed them." WITH "Keys added by hand in a running template stay valid because the repair keeps their signing master key."
- REPLACE "The repair doesn't detect systems where someone manually deleted only the key file or handle a custom GPGDir." WITH "The repair misses systems where only the key file was deleted by hand and doesn't handle a custom GPGDir."
- REPLACE "QubesOS/qubes-builder-archlinux#83 fixes new images in the builder. Each PR works on its own." WITH "QubesOS/qubes-builder-archlinux#83 fixes new images. Each PR works independently."
- REPLACE "I ran this on Qubes OS 4.3.2 with the published template archlinux 4.3.0-202608190001, on a fresh clone for each run, with packages built by makepkg from v4.3.48 with and without this commit." WITH "I tested makepkg builds of v4.3.48 with and without this commit on Qubes OS 4.3.2. Each run used a fresh clone of the published archlinux 4.3.0-202608190001 template."
- REPLACE "With the v4.3.48 package, the key file stayed on the root volume and the package signed with the published key installed." WITH "With the control build, the key file stayed on the root volume and pacman installed the package signed with the published key."
- REPLACE "Afterwards, a full `pacman -Syu` of the repaired template upgraded 308 packages with exit status 0, and a key added by hand before the upgrade still verified." WITH "On the repaired template, `pacman -Syu` upgraded 308 packages (exit 0), and a key added by hand before the upgrade still verified."
- REPLACE "No R4.2 template ran live, only its keyring in container tests (full logs: PROOF_URL)." WITH "R4.2 coverage was limited to keyring tests in a container (full logs: PROOF_URL)."

### Reader

1. This fixes a compromised pacman trust root in existing community Arch Linux templates. The upgrade replaces trust in the published master key while preserving keys users added themselves.

2. An attacker controlling an update mirror can get a package installed as root in the template, affecting every qube based on it. Templates built since January 2021, their clones and standalone qubes are affected because the template package includes the private master key.

3. On upgrade, `qubes-vm-core` signs the installed keyrings’ keys with a master key held in RAM, then removes the published key and its private file from disk. If signing fails, it leaves the keys in place and retries on the next upgrade.

4. The repair preserves trust in manually added keys and avoids breaking updates if signing fails. It also repairs existing installations independently of the builder fix for new images.

5. I’d check how the repair distinguishes published keys from legitimate persistent keys, whether trust survives a reboot, and whether a partial failure leaves the next upgrade able to finish the repair. I’d also ask how users who already deleted the private key file should remove the remaining trust.

6. I would have skimmed these sentences:

   > A bind mount reveals it.

   > One line on stderr says so, and the next upgrade tries again.

   > Written with AI assistance: AI models found the bug, wrote the patch and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand.

7. Yes. The visible description says pacman rejected the test package after the upgrade. I’d open the fold to see whether ordinary updates and manually trusted keys still worked after a reboot, and whether the signing failure and retry were tested.
