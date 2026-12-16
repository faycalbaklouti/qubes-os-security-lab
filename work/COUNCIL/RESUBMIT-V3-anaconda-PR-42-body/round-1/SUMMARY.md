# Council RESUBMIT-V3-anaconda-PR-42-body, round 1 (prose, QubesOS/qubes-anaconda), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-round1.md: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 51 s |
| reader body-round1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-round1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-anaconda-PR-42-body/round-1/cut-body-round1.md` (14 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised UpdateVM controls which package files dom0 receives during an update, and in R4.3 dom0 accepts a package signed with any key in its RPM database, even one that no dom0 update repository uses." WITH "A compromised UpdateVM chooses which packages dom0 receives. In R4.3, dom0 accepts packages signed with any key in its RPM database, even keys no dom0 update repository uses."
- REPLACE "The UpdateVM can't sign packages itself, but it can offer packages that already carry a signature, such as development builds of dom0 packages signed with the devel host key." WITH "The UpdateVM can't sign packages itself, but it can offer existing dom0 development builds signed with the devel host key."
- REPLACE "I showed that `rpmcanon`, the first check that `qubes-receive-updates` runs, accepts such a package on a dom0 installed from the R4.3.2 ISO. It refuses the same package on a dom0 installed with this change." WITH "The first `qubes-receive-updates` check, `rpmcanon`, accepted such a package on a fresh R4.3.2 install and refused it on a patched install."
- REPLACE "I didn't install such a package all the way, and I didn't show any harm from one." WITH "I didn't complete the package installation or demonstrate harm."
- REPLACE "The `50-qubes.ks` post-script imports every file in `/etc/pki/rpm-gpg`, and qubes-release puts these two key files there for other uses." WITH "The `50-qubes.ks` post-script imports everything in `/etc/pki/rpm-gpg`, including both keys that qubes-release ships for other uses."
- REPLACE "This change removes that post-script. The only keys imported are now the ones Anaconda takes from the Qubes OS profile. The profile now lists the three keys that the dom0 repository files name: Fedora 41 and the `$releasever` primary and unstable keys." WITH "Removing that post-script leaves Anaconda to import only the keys in the Qubes OS profile. The profile now lists the three keys named by the dom0 repositories: Fedora 41 and the `$releasever` primary and unstable keys."
- REPLACE "A devel install also logs one failed import and continues, because qubes-release ships no devel unstable key." WITH "It logs one failed import and continues because qubes-release ships no devel unstable key."
- REPLACE "The installer also stops importing key files that a custom kickstart's `%post` puts into `/etc/pki/rpm-gpg`." WITH "The installer no longer imports keys added to `/etc/pki/rpm-gpg` by a custom kickstart's `%post`."
- REPLACE "Removing the two key files from qubes-release alone wouldn't be enough, because the glob would stay and the next key file added there would be trusted again." WITH "Removing just those two files from qubes-release would leave the glob trusting any key added later."
- REPLACE "On `main`, QubesOS/qubes-core-admin-linux#254 already makes dom0 check updates only against the keys of the enabled repositories, so this change only adds hardening there." WITH "On `main`, QubesOS/qubes-core-admin-linux#254 already restricts dom0 update checks to enabled repositories' keys, so this change is hardening there."
- REPLACE "Existing installs keep the two keys, and QubesOS/qubes-qubes-release#38 removes them. That is why the issue should stay open after this merge." WITH "Keep the issue open after this merge: existing installs retain both keys until QubesOS/qubes-qubes-release#38 removes them."
- REPLACE "I ran unattended installs of the R4.3.2 ISO in a KVM virtual machine with three installers: as released, built from `main`, and built from this change." WITH "I ran unattended R4.3.2 ISO installs in KVM with the released installer and builds from `main` and this change."
- REPLACE "In all three installs the other post-scripts still ran, and packages signed with the kept keys still verify." WITH "In all three installs the other post-scripts ran and packages signed with the retained keys verified."
- REPLACE "I booted one more install with this change: initial setup finished with every default, all four templates were installed, and sys-net, sys-firewall, sys-usb and sys-whonix ran." WITH "On another patched boot, initial setup finished with all defaults and installed all four templates. sys-net, sys-firewall, sys-usb and sys-whonix ran."

### Reader

1. The Qubes installer imports more RPM signing keys into dom0 than its update repositories need. This PR limits the keys trusted on new installations and leaves cleanup of existing installations to a separate PR.

2. On R4.3, a compromised UpdateVM can offer an existing development build signed with a key that dom0 trusts even though none of its update repositories use it. The package passed the first signature check on a fresh R4.3.2 installation. Successful installation and harm weren't demonstrated.

3. It removes the kickstart script that imports every key in `/etc/pki/rpm-gpg` and lets Anaconda import the three keys listed in the Qubes OS profile instead.

4. Removing just the two unnecessary keys would leave the installer trusting any new key added to that directory. An explicit list prevents that from happening again.

5. I'd check that normal dom0 updates still work on both release and development installations, whether the failed import on development installs is avoidable, and whether custom kickstarts need migration instructions.

6. I'd have skimmed these sentences:

   > The first `qubes-receive-updates` check, `rpmcanon`, accepted such a package on a fresh R4.3.2 install and refused it on a patched install.

   > R4.3 has neither change, and this commit cherry-picks to `release4.3` unchanged.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests in KVM virtual machines and a container, with nothing checked by hand.

7. Yes. I'd want to see which keys actually ended up in the RPM database after installation and whether legitimate updates still passed. The visible text gives the result for the unwanted package but doesn't say whether normal updates were tested.
