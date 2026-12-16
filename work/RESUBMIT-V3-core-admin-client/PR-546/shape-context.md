# Shape review input: QubesOS/qubes-core-admin-client#546

Base: main e0746d6fe3540e4f0e8d62556d931290aa7f1511. Branch head 539765f46e5d6cec7882d915e0ae9b2bf9339b71, tree d3341bcf38f82820eb67777a83865f92e9948d75. Two commits: the fix, then the test that needs it (the 15 Dec rule: tests in their own commits).

Symptom: qvm-template install (run as the dom0 user) unpacks a template package with tar, then truncate and qvm-template-postprocess follow symlinks from the package. A package whose root.img.part.00 links to a dom0 file cuts that file to 512 bytes; one whose root.img links to a dom0 file gets it copied into the new template's root volume. The posted PR head 1657a8a refused symlinks with os.walk(), but os.walk() skips a directory it can't list, and tar run by a normal user keeps the package's directory mode (0300 hid the link while truncate still reached it; reproduced as a non-root user).

`git diff --shortstat origin/main`:  2 files changed, 52 insertions(+)
