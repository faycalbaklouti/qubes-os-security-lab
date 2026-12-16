### Qubes OS release

R4.3 (qubes-builderv2 main, da52b9d)

### Brief summary

An attacker who can modify downloads on the network path or through a compromised mirror can put template RPMs without a valid Qubes signature into the cache of an ISO build that sets `cache.templates`. I reproduced this in Fedora 41 and 44 containers, where `make iso-templates-cache` accepted an unsigned template RPM and one signed with an unrelated key. It exited 0 despite `gpgcheck=1` in the repository file. I think the signed ISO built from that cache would contain both RPMs.

The weekly testing config (qubes-release-configs `R4.3/qubes-os-r4.3-iso-online-testing.yml`) sets `cache.templates`. I don't know whether release builds set it.

### Steps to reproduce

1. Build a test template RPM, unsigned or signed with a non-Qubes template key.
2. Serve it from a local repository and point the kickstart's template repository (`qubes-templates-itl`) at it, with `gpgcheck=1` and a `gpgkey` set.
3. Run `make iso-templates-cache` from `qubesbuilder/plugins/installer`.
4. List the builder's `repository/templates` directory.

### Expected behavior

The target fails for any template RPM not signed with a Qubes template key.

### Actual behavior

make exits 0 and the RPM is in the template cache.

### Additional information

`dnf download` does not check signatures, and no later step checks them: https://github.com/QubesOS/qubes-builderv2/blob/da52b9d247ad3c6bc0ca5d9ce1b55c923d4bc2c0/qubesbuilder/plugins/installer/Makefile#L152

The fix, QubesOS/qubes-builderv2#275, checks the signature of every cached template RPM with the keys of the kickstart's repositories, except the Fedora ones.

The embedded template RPMs passed signature checks on the published R4.3.0, R4.3.1 and R4.3.2 ISOs ([comment below](https://github.com/QubesOS/qubes-issues/issues/11391#issuecomment-7649599327)).

I did not run a full ISO build or install. Proof and full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/QubesOS__qubes-issues__11391/README.md

<details><summary>Stock <code>make iso-templates-cache</code>, Fedora 41</summary>

The builder's kickstart parser wrote this repository file, and the Fedora 44 run (rpm 6.0.2) gives the same results (prefix-fc44.log).

```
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
```

</details>

Written with AI assistance: an AI found the bug, ran the container tests, checked the published ISOs and wrote this text, but no person re-ran the steps.
