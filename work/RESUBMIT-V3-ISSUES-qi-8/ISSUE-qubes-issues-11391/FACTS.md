Issue: QubesOS/qubes-issues#11391, open (closed on 14 Dec by a commit on a fork, then reopened; fepitre: "It should have never closed the issue while wrongly closing PR on my repo."). Maintainers labelled it security and P: major. Bug report template.
Title (new, no component prefix, tag from the confirmed kind judgement): ISO builds that cache templates accept template RPMs without a valid Qubes signature [sec:high]
Fix: QubesOS/qubes-builderv2#275 by fepitre (maintainer), open, commit "installer: verify templates cache signatures" (Supersedes QubesOS/qubes-builderv2#273). Our QubesOS/qubes-builderv2#273 is superseded. So the issue stays short and points to #275; it does not explain or advertise #273.
Thread context (do not repeat, do not answer): ryrona2 asked whether official ISOs are affected; our comment below answers it (the published R4.3.0, R4.3.1 and R4.3.2 ISOs verify with the release key and every embedded template RPM passes a strict signature check against only the Qubes 4.3 template keys; R4.2 ISOs not checked). The later discussion about dom0 updates is unrelated to this issue. Nobody quoted the issue body.

Qubes OS release: R4.3; qubes-builderv2 main (still on da52b9d, 15 Dec).

Security grounds (must open the Brief summary):
- Attacker: someone on the network path of an ISO build, or a compromised mirror.
- Boundary: template RPMs go into a Qubes OS ISO that the build then signs, without any check that Qubes signed them.
- Precondition: an ISO build that sets cache.templates. The public weekly testing config (qubes-release-configs R4.3/qubes-os-r4.3-iso-online-testing.yml) sets it. Whether release builds set it only maintainers know; the published R4.3 ISOs checked clean (comment below).
- Shown: in Fedora 41 and Fedora 44 containers, the real `make iso-templates-cache` target accepted an unsigned template RPM and one signed with an unrelated key into the template cache (make exit 0), although the repository file has gpgcheck=1.

What the user sees: nothing during the build; `make iso-templates-cache` succeeds.
Cause: `dnf download` does not check signatures, and nothing later checks the downloaded template RPMs. Permalink: https://github.com/QubesOS/qubes-builderv2/blob/da52b9d247ad3c6bc0ca5d9ce1b55c923d4bc2c0/qubesbuilder/plugins/installer/Makefile#L152

Steps to reproduce (as run in the containers):
1. Serve a template RPM that is unsigned, or signed with a key that is not a Qubes template key, from a repository that the kickstart's template repository points to (repository file with gpgcheck=1).
2. Run `make iso-templates-cache` from qubesbuilder/plugins/installer.
3. Look in the builder's repository/templates directory.
Expected: the target fails for any template RPM not signed with a Qubes template key.
Actual (observation): make exits 0 and the RPM is in the template cache.

Decisive trace lines for one fold (prefix.log, Fedora 41, stock Makefile):
--- [unsigned] rpm -K of the served package (no keys imported):
        Header SHA256 digest: OK
        Payload SHA256 digest: OK
--- [unsigned] make exit=0 ; cached files:
    qubes-template-fake-4.3.0-4.3.0-1.noarch.rpm
RESULT[unsigned]: ACCEPTED into ISO template cache
--- [signed-attacker] rpm -K of the served package (no keys imported):
        Header V4 RSA/SHA256 Signature, key ID f37f5cb3: NOKEY
--- [signed-attacker] make exit=0 ; cached files:
    qubes-template-fake-4.3.0-4.3.0-1.noarch.rpm
RESULT[signed-attacker]: ACCEPTED into ISO template cache
Not run: a full ISO build and install.
Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/QubesOS__qubes-issues__11391/README.md (prefix.log and prefix-fc44.log: stock Makefile, Fedora 41 and 44)
Workaround: none needed for users of the published R4.3 ISOs.
Disclosure sentence facts: the AI found the bug, ran the container tests, checked the published ISOs and wrote this text; a person did not re-run the steps by hand.

Decisions after council round 1 (follow these):
- Title: The ISO builder caches template RPMs without a valid Qubes signature [sec:high]
- Brief summary opens with the grounds: an attacker who can modify the download (on the network path or through a compromised mirror) of an ISO build that sets cache.templates. What was shown: the target accepted both RPMs into the template cache. Consequence (not tested, no full ISO build ran): the ISO built from that cache, which the build then signs, would contain them. Name the weekly testing config as one that sets cache.templates; release builds: only maintainers know.
- Steps describe the setup in words (no ready script exists): 1. build a test template RPM, unsigned or signed with a key that is not a Qubes template key; 2. serve it from a local repository and point the kickstart's template repository (qubes-templates-itl) at it, gpgcheck=1 with a gpgkey set; 3. run `make iso-templates-cache` from qubesbuilder/plugins/installer; 4. list the builder's repository/templates directory.
- Additional information: cause permalink; fix QubesOS/qubes-builderv2#275 (do not mention #273); the published ISOs sentence: "The embedded template RPMs passed signature checks on the published R4.3.0, R4.3.1 and R4.3.2 ISOs" with a link to https://github.com/QubesOS/qubes-issues/issues/11391#issuecomment-7649599327; limitation: no full ISO build or install; one plain fold; proof link.
- The fold (title: Stock `make iso-templates-cache`, Fedora 41), exactly these lines:
[qubes-templates-itl]
name=qubes-templates-itl
enabled=1
baseurl=file:///work/repo
gpgcheck=1
gpgkey=file:///work/trusted.asc

--- [unsigned] make exit=0 ; cached files:
    qubes-template-fake-4.3.0-4.3.0-1.noarch.rpm
RESULT[unsigned]: ACCEPTED into ISO template cache
--- [signed-attacker] rpm -K of the served package (no keys imported):
        Header V4 RSA/SHA256 Signature, key ID f37f5cb3: NOKEY
--- [signed-attacker] make exit=0 ; cached files:
    qubes-template-fake-4.3.0-4.3.0-1.noarch.rpm
RESULT[signed-attacker]: ACCEPTED into ISO template cache
  One sentence before the fold content: the repository file was written by the builder's kickstart parser; the Fedora 44 run (rpm 6.0.2) gives the same results (prefix-fc44.log).
- End with the disclosure sentence.
