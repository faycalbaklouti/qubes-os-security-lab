# Council RV3CAL-712-PROSE, round 1 (prose, QubesOS/qubes-core-agent-linux), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 33 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RV3CAL-712-PROSE/round-1/cut-body-r1.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "An attacker who controls one of a template's update mirrors can get a package installed as root in a community Arch Linux template, and from there it runs in every qube based on that template." WITH "An attacker controlling one update mirror can get a package installed as root in a community Arch Linux template. It then runs in every qube based on that template."
- REPLACE "This works because pacman in the template trusts a master key whose secret part ships in the public template package." WITH "The template's pacman trusts a master key whose secret part ships in the public template package."
- REPLACE "I showed this on Qubes OS 4.3.2 with the published template archlinux 4.3.0-202608190001. There, pacman installed a package from a test repository signed with the key taken from the template package. After upgrading qubes-vm-core with this change, pacman refused it." WITH "Pacman installed a package from a test repository signed with the key from the public template package. It refused the same package after the patched qubes-vm-core upgrade."
- REPLACE "The key file sits on the root volume, below the ramfs that is mounted on `private-keys-v1.d`. A running template hides it, but a bind mount shows it." WITH "In a running template, the ramfs on `private-keys-v1.d` hides the key file on the root volume. A bind mount reveals it."
- REPLACE "The change applies when qubes-vm-core is upgraded. For each key file found below the ramfs, it signs the keys of the installed keyrings with a master key that exists only in the ramfs." WITH "On upgrade, qubes-vm-core signs the keys of the installed keyrings for each key file it finds below the ramfs. The signing master key exists only in the ramfs."
- REPLACE "It then deletes the published key from the keyring and deletes its file from the root volume." WITH "It then deletes the published key from the keyring and its file from the root volume."
- REPLACE "Keys added by hand in a running template stay valid, because their signatures come from a master key the repair doesn't delete." WITH "Keys added by hand in a running template stay valid because the repair keeps the master key that signed them."
- REPLACE "The change does not cover two cases. It doesn't detect a system where someone deleted only the key file by hand, and it doesn't handle a custom GPGDir." WITH "The repair doesn't detect systems where someone manually deleted only the key file or handle a custom GPGDir."
- REPLACE "The packages were built with makepkg from v4.3.48 and from v4.3.48 plus this commit, and `PKGBUILD.install` is the same on v4.3.48 as on main." WITH "I built both packages with makepkg from v4.3.48, with and without this commit. `PKGBUILD.install` is identical on v4.3.48 and main."
- REPLACE "With this commit, the key file was gone and pacman refused the package, also after a second upgrade, after a restart and in an app qube." WITH "With this commit, the key file was gone and pacman refused the package, even after a second upgrade, after a restart and in an app qube."
- REPLACE "Full logs are on the proof page: PROOF_URL" WITH "Full logs: PROOF_URL"

### Reader

1. Community Arch Linux templates trust a pacman signing key whose private half is public. This PR repairs existing installations on upgrade, while a separate builder fix covers new images.

2. Someone controlling an update mirror can get a malicious package installed as root in an affected template, compromising the qubes based on it. Templates built since January 2021, their clones and standalone qubes are affected.

3. On upgrade, `qubes-vm-core` signs the installed keyrings' keys with the master key held in RAM, then removes the published key from the keyring and disk. If signing fails, it leaves the old key in place and retries on the next upgrade.

4. Replacing the compromised trust without rebuilding the whole keyring preserves manually added keys. Signing before deletion keeps updates working if the repair fails.

5. How does the repair distinguish a published key from a legitimate private key below the ramfs? I'd also check that the repaired trust survives a reboot, ordinary updates still work, and a failed repair can safely run again.

6. I skimmed these sentences:
   > Pacman installed a package from a test repository signed with the key from the public template package.

   > It refused the same package after the patched qubes-vm-core upgrade.

   > Written with AI assistance: AI models found the bug, wrote the patch and this description, and ran the tests on Qubes OS 4.3.2, with no step done by hand (the proof page names the model for each step).

7. Yes. I'd want to see that pacman rejects the compromised signature after a reboot but still accepts legitimate packages, including those signed by manually trusted keys.
