`update-rpmbuildinfo` hashes `$dir/$name` without rejecting path separators or `..`, letting a build container reference files outside the build directory on the signing host (hardening fix; preserves re-signing of already-signed files).

Validate filename components in `update-rpmbuildinfo`.

This also turns a listed file that wasn't copied out of the build into a signing error. Before, the script signed a buildinfo that silently dropped that file from `Signed-Checksums-Sha256` and exited 0.

Tested against `qubes-builderv2` unit tests (`116` pass, same `1` env failure as baseline) and re-signing tests. Not tested with live `reprepro`.

Fixes QubesOS/qubes-issues#11390

Written with AI assistance.
