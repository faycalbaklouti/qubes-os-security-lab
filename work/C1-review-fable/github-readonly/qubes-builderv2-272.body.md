`update-rpmbuildinfo` hashes `$dir/$name` without rejecting path separators or `..`, letting a build container reference files outside the build directory on the signing host (hardening fix; preserves re-signing of already-signed files).

Validate filename components in `update-rpmbuildinfo`.

Tested against `qubes-builderv2` unit tests (`116` pass, same `1` env failure as baseline) and re-signing tests. Not tested with live `reprepro`.

Fixes QubesOS/qubes-issues#11390

Written with AI assistance.
