### Qubes OS release

Qubes OS 4.3 (`qubes-builderv2` `main` `12fc331b`)

### Brief summary

`update-rpmbuildinfo` builds file paths from unvalidated `$dir/$name` entries produced in the build container, allowing `../` traversal to hash and include sizes of arbitrary files on the signing host. Hardening fix (a compromised build container can already have its own `.rpm` signed by the same key).

### Steps to reproduce

1. Pass a buildinfo file containing a `../` filename entry to `update-rpmbuildinfo`.
2. Observe it opening and hashing paths outside the target directory.

### Expected behavior

`update-rpmbuildinfo` validates filenames to reject path separators and `..` while still allowing re-signing of already-signed files.

### Actual behavior

Arbitrary relative paths are resolved and hashed on the signing host.

### Additional information

Checked in containers, not on a Qubes OS system.

PR: https://github.com/QubesOS/qubes-builderv2/pull/272

A buildinfo file listing `../outside_secret.txt` on `main`: the file outside the build directory is hashed into the signed output ([log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/QubesOS__qubes-issues__11389-11390/builderv2-checks.log)):

```text
  traversal name rc=0 
  signed output contains hash+size of ../outside_secret.txt:  0f6254399c595c11ac8dda2181192977cb377d4239f2d20ac8d66e91d8b79755 23 ../outside_secret.txt
```

With the PR ([log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/QubesOS__qubes-issues__11389-11390/builderv2-checks-v2.log)):

```text
  traversal name rc=1 ERROR: invalid file name in buildinfo: '../outside_secret.txt'
  signed output contains hash+size of ../outside_secret.txt: 
```

Signing and re-signing a normal buildinfo still work with the PR (`rc=0`, result verifies). Unit tests: 116 pass, with the same 1 environment failure as on `main` (`test_template_upload_pushes_a_repository_with_nothing_published`); that run used the first version of the fix ([log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/QubesOS__qubes-issues__11389-11390/builderv2-pytest.log)).

Written with AI assistance.
