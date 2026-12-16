# Council RV3CAL-712-PROSE, round 3 (prose, QubesOS/qubes-core-agent-linux), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r3.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 35 s |
| reader body-r3.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r3.md

Cut text: `/srv/lanes/council/RV3CAL-712-PROSE/round-3/cut-body-r3.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A qube based on the template can also read that key from the root volume." WITH "Those qubes can also read that key from the root volume."
- REPLACE "Pacman installed a package from a test repository signed with that key but refused the same package after the patched qubes-vm-core upgrade." WITH "Pacman installed a package from a test repository signed with that key but refused it after the patched qubes-vm-core upgrade."
- REPLACE "Keys added by hand in a running template stay valid because the repair keeps their signing master key." WITH "Keys added by hand in a running template stay valid because their signing master key stays."
- REPLACE "The repair misses systems where only the key file was deleted by hand and doesn't handle a custom GPGDir." WITH "The repair misses systems with only the key file deleted by hand or a custom GPGDir."
- REPLACE "With the control build, the key file stayed on the root volume and pacman installed the package signed with the published key." WITH "With the control build, the key file stayed on the root volume and pacman installed the test package."
- REPLACE "R4.2 coverage was limited to keyring tests in a container (full logs: PROOF_URL)." WITH "R4.2 had only container keyring tests (full logs: PROOF_URL)."

### Reader

1. The community Arch Linux template ships a private master key that pacman trusts, so anyone with a copy can sign packages that pacman accepts. This PR repairs existing installations on upgrade, while qubes-builder-archlinux#83 fixes new images.

2. An attacker controlling an update mirror can get a package installed as root in the template, affecting every qube based on it. Templates built since January 2021, their clones and standalone qubes are affected.

3. On upgrade, qubes-vm-core signs the installed keyrings’ keys with a master key held in ramfs, then removes the exposed master key and its private file from disk. If signing fails, it deletes nothing and retries on the next upgrade.

4. The master key in ramfs stays private. Using it preserves trust in the installed keyrings and manually added keys. Looking beneath the ramfs finds the exposed key file that the running template normally hides.

5. I’d check that a failed or interrupted upgrade can be retried safely, that legitimate updates and manually added keys still work, and that the exposed key is no longer trusted after a successful upgrade. How should users with a custom `GPGDir` or a manually deleted key file repair their systems?

6. I would have skimmed these sentences:

   > I showed this on Qubes OS 4.3.2 with the published template.

   > Pacman installed a package from a test repository signed with that key but refused it after the patched qubes-vm-core upgrade.

   > One line on stderr says so, and the next upgrade tries again.

   > Written with AI assistance: AI models found the bug, wrote the patch and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand.

7. Yes. I’d want to see that pacman rejected the test package because the exposed key lost its trust, and that legitimate updates still worked afterward.
