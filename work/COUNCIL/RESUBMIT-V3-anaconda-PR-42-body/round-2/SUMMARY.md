# Council RESUBMIT-V3-anaconda-PR-42-body, round 2 (prose, QubesOS/qubes-anaconda), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-round2.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 40 s |
| reader body-round2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-round2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-anaconda-PR-42-body/round-2/cut-body-round2.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I ran unattended R4.3.2 ISO installs in KVM with the released installer and builds from `main` and this change. The released and `main` installers leave five keys, and `rpmcanon` accepts a package signed with the devel host key. This change leaves three keys" WITH "In unattended R4.3.2 ISO installs under KVM, the released and `main` installers left five keys, and `rpmcanon` accepted a package signed with the devel host key. The patched installer left three keys"
- REPLACE "and `rpmcanon` refuses that package with" WITH "and `rpmcanon` refused it with"
- REPLACE "In all three installs the other post-scripts ran and packages signed with the retained keys verified. qvm-template still accepts the copied Whonix gateway template." WITH "In all three installs, the other post-scripts ran, packages signed with the retained keys verified, and qvm-template accepted the copied Whonix gateway template."
- REPLACE "On another patched install, initial setup finished with all defaults and installed all four templates. sys-net, sys-firewall, sys-usb and sys-whonix ran." WITH "On another patched install, initial setup with defaults installed all four templates; sys-net, sys-firewall, sys-usb and sys-whonix ran."
- REPLACE "All logs are on the proof page: PROOF_URL" WITH "[All logs](PROOF_URL)"

### Reader

1. This narrows the RPM keys trusted by dom0 on fresh Qubes installations. It closes a gap in R4.3 update verification and provides additional hardening on `main`, where the update checks already restrict which keys they accept.

2. On a fresh R4.3 installation, a compromised UpdateVM can offer existing development builds signed with a key that no dom0 update repository uses. The first signature check accepts them. Successful installation or harm was not demonstrated.

3. It removes the kickstart script that imports every key in `/etc/pki/rpm-gpg` and lets Anaconda import the three keys listed in the Qubes OS profile. Existing installations need a separate fix.

4. Explicitly listing the repository keys prevents future additions to the directory from silently becoming trusted. Removing the two unwanted keys from the release package would leave that problem in place.

5. I'd check that normal updates work after a fresh installation, that the missing unstable key on devel installations doesn't mask other import failures, and whether custom kickstarts need migration instructions. I'd also check that the profile covers every supported dom0 repository on both branches.

6. I would have skimmed these sentences:

   > I showed that the first `qubes-receive-updates` check, `rpmcanon`, accepted such a package on a fresh R4.3.2 install and refused it on a patched install.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests in KVM virtual machines and a container, with nothing checked by hand.

7. Yes. I'd want to see which keys actually ended up in the RPM database after installation, whether legitimate updates still passed, and how the devel installation behaved when the key import failed.
