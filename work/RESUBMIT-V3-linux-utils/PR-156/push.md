# Push for QubesOS/qubes-linux-utils#156 (pr-revision)

Head branch `faycalbaklouti:filecopy-crc-slice4-64k-chunks` (the name keeps the old wording; renaming needs a new PR).
The revision replaces its two commits with three new ones on current `main`; force-push once.

| | |
|---|---|
| replaces head (read 16 Dec) | `97b92690cc274a8cd0407161711f7d854a051045` (base `caf6beb`, 2 commits, 5 files, +531/-9) |
| new head (unsigned) | `442aee14b0a0a323c8be87a7a784be5b58dfa663` |
| commits | `dd1564e6` Add a test for the file copy checksum; `db79a676` Compute the file copy checksum with zlib; `442aee14` Copy file data in 64 KiB chunks |
| base | `main` `3272160ced6ab83cdb43549c19b9e0c049f52e13` |
| tree (shape round 3, ship) | `04cb1399946d716dd23bf2ffc74f741b4bc987a7` (7 files, +41/-105 against main) |
| bundle | `qubes-linux-utils-156.bundle`, ref `filecopy-crc-slice4-64k-chunks`, needs `3272160`, sha256 `291e1d0c3dbbc4d3666c4db050fd034aeeff9a04e28b01257165b2bf2b042f92` |
| author and committer | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers |

1. Fresh clone of `https://github.com/QubesOS/qubes-linux-utils.git`; `git bundle verify <bundle>`;
   `git fetch <bundle> filecopy-crc-slice4-64k-chunks:rev`.
2. Check `git rev-parse rev^{tree}` is `04cb1399946d716dd23bf2ffc74f741b4bc987a7` and the three commits' author and
   committer are the noreply identity.
3. Sign the three commits without changing trees or messages, e.g. `git checkout rev && git rebase --exec
   'git commit --amend --no-edit --no-verify -S' origin/main`; check the tree hash again and
   `git log --show-signature origin/main..HEAD`.
4. `git push --force-with-lease=filecopy-crc-slice4-64k-chunks:97b92690cc274a8cd0407161711f7d854a051045 <fork>
   HEAD:filecopy-crc-slice4-64k-chunks`.
5. Replace the PR body with `body.md` (https://github.com/faycalbaklouti/qubes-os-security-lab/blob/13f990f7e995180d201cd90452e46255da708eeb/proofs/QubesOS__qubes-linux-utils__156/README.md -> the proof permalink) and the title with `title.txt`
   (`Faster file copy checksum and 64 KiB chunks [perf:low]`).

No maintainer asked for this change (no review on the PR), so there is no reply.
