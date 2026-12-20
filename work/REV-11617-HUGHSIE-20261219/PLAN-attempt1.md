# REV-11617-HUGHSIE-20261219: plan

## Problem

hughsie, the fwupd maintainer, on fwupd/fwupd#11617 (19 Dec 15:23 UTC): "I am getting a bit frustrated by the amount of code the qubes support requires. Now that jcat is handled inside fwupd, we shouldn't really be requiring to use `jcat-tool verify`". The PR adds 65 non-test lines (an openssl PKCS#7 check) on top of dom0's `jcat-tool verify`, so the answer has to leave less code and still never accept unsigned metadata.

State: PR head 8291e6e6 on base c1774c693, open, nothing after his comment (GitHub API, 20 Dec 20:29 UTC), no reply of ours sent or queued.

## Facts (fwupd main 1a54fb07, 20 Dec)

1. `qubes-fwupdmgr refresh`: the UpdateVM downloads metadata and jcat, dom0 runs `jcat-tool verify`, then `fwupdmgr refresh FILE JCAT REMOTE`. The daemon (`fu_engine_update_metadata()`) requires a checksum and at least one PKCS#7 signature that verifies (`REQUIRE_CHECKSUM | REQUIRE_SIGNATURE`, its own JCat engines) and refuses metadata whose signing time is not newer than the copy it holds.
2. `qubes-fwupdmgr update-heads`: same download and `jcat-tool verify`, then Python parses the XML. fwupd never sees this metadata; this is the path the PR's finding is about.
3. libjcat moved into fwupd on 15 May (ce55a6b61). The only runtime `Requires: libjcat` left in the spec are the two Qubes subpackages. `fwupdtool jcat-verify` checks blobs one by one like `jcat-tool`, so a checksum-only jcat passes it too: swapping the binary keeps the bug.
4. `--ignore-postquantum` (Filip Gołaś, 3mdeb, May 2026) exists only because `jcat-tool verify` fails on the post-quantum blob. The daemon needs one valid signature.
5. Live LVFS data, generation 09287: `firmware.xml.xz` (update-heads' default) is signed at 21:41:39 UTC, `firmware.xml.zst` (the lvfs remote's file on zstd builds such as Fedora) at 21:43:33 UTC. The public stable (4,553 components) and testing (960) metadata contain no Heads component.

## Options (non-test lines on main)

| | Change | Lines | Trade-off |
|---|---|---|---|
| A | Drop dom0 `jcat-tool verify` and `--ignore-postquantum`; update-heads hands its copy to `fwupdmgr refresh` before parsing it | about -80/+6, and the dom0 `Requires: libjcat` | fwupd refuses update-heads' `.xz` whenever it holds the newer `.zst` from `refresh` (114 s older today), so update-heads fails after each refresh until LVFS regenerates; with `--url`, update-heads overwrites the lvfs remote's metadata |
| B | As A, but update-heads parses fwupd's own verified copy (the remote's `FilenameCache`) after offering it the download | about -80/+15 | update-heads changes its data source; custom `--url` metadata has no place without replacing a remote's copy; needs zstd parsing |
| C | Drop update-heads (module, command, tests, docs) and dom0 `jcat-tool verify`; dom0 only copies files for fwupd | about -530, and 7 images | removes an experimental feature 3mdeb wrote; the public metadata has no Heads firmware today |
| D | Drop `jcat-tool verify`, keep the Qubes package's openssl check (patch 0011) for all metadata | about -80/+51 | keeps wrapper-side crypto |
| E | Keep the PR as it is | +65/-1, +116 test | what his comment objects to |

## What the maintainers prefer (evidence)

- hughsie on fwupd#8821 (2 Mar 2026): "I don't think the solution to 'we don't trust your crypto' should be 'we're doing to do our own crypto instead'." This rules out D and E.
- hughsie on fwupd#11617 (19 Dec): no `jcat-tool verify`. A, B and C all remove it, its post-quantum workaround and this PR's openssl check.
- marmarek on fwupd#8821 wants "extra pre-verification _too_"; Qubes R4.3 keeps it downstream in patch 0011, so the upstream change doesn't alter the Qubes package.
- A, B and C differ only in update-heads, the one command fwupd never verifies for: a known regression (A), a redesign (B) or removing the feature (C). Choosing between them is the maintainer's call (and 3mdeb's for the feature), so no option is clearly what he asked for.

## Decision

(b): push nothing. Reply with one question: drop update-heads (C), or keep it and have it hand its metadata to fwupd first (A, or B if he prefers)? Either answer removes dom0's `jcat-tool verify`, `--ignore-postquantum` and this PR's openssl check, and the next lane implements it with tests in their own commit, the shape review and the end-to-end re-run.

Reply shape, 3-4 short sentences: agree; fwupd already requires a signature when refresh hands it the files; update-heads is the exception, and the public metadata has no Heads firmware; the question. It ends with `Written with AI assistance (...)`.
