1. The community Arch Linux template ships a private signing key that pacman trusts. This change repairs existing installations on upgrade, while a separate builder fix covers new images.

2. An attacker controlling an update mirror can install a package as root in the template, affecting every qube based on it. Templates built since January 2021, their clones and standalone qubes are affected.

3. On upgrade, `qubes-vm-core` signs the installed keyrings’ keys with another master key, then removes the exposed key from pacman’s keyring and the underlying root volume. If signing fails, it leaves the keys in place and retries on the next upgrade.

4. The ramfs hides the exposed key file without removing it. Re-signing before deletion keeps updates working, and retaining the other master key preserves trust in manually added keys.

5. Does pacman still trust legitimate packages and reject packages signed with the exposed key after a reboot, when the ramfs is gone? How can users tell whether they need manual repair if they previously moved or deleted the underlying key file?

6. I would have skimmed these sentences:

   > I showed this on Qubes OS 4.3.2 with the published template.

   > Written with AI assistance: AI models found the bug, wrote the patch and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand (models: code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon).

7. Yes. The visible text says pacman rejected the test package after the upgrade. I’d open the fold to check whether the tests also covered reboot, ordinary updates, manually trusted keys and signing failures.
