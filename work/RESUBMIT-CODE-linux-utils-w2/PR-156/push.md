# Push for QubesOS/qubes-linux-utils#156 (pr-revision)

The PR head branch is `faycalbaklouti:filecopy-crc-slice4-64k-chunks` (its name keeps the old wording; renaming would
need a new PR). The revision replaces its two commits with two new ones; force-push once.

| | |
|---|---|
| replaces head | `97b92690cc274a8cd0407161711f7d854a051045` (base `caf6beb0f4a5`, 2 commits, 5 files, +531/-9) |
| new head (unsigned) | `8985917b4635e1660f988353d4dcddd9a6182bdf` |
| commits | `a02b4614` "Compute the file copy checksum with zlib", `8985917b` "Copy file data in 64 KiB chunks" |
| base | `main` `3272160ced6ab83cdb43549c19b9e0c049f52e13` (rebased; the old head was one commit behind) |
| tree | `11e4dbf9786d0df158959d1c5356915f8e1f6e8d` (7 files, +40/-105 against main) |
| bundle | `qubes-linux-utils-156-rev.bundle`, ref `filecopy-crc-slice4-64k-chunks`, needs `3272160` (sha256 in the queue item) |
| author and committer | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers |

1. Fresh clone of `https://github.com/QubesOS/qubes-linux-utils.git`; `git bundle verify <bundle>`;
   `git fetch <bundle> filecopy-crc-slice4-64k-chunks:rev`.
2. Check `git rev-parse rev^{tree}` is `11e4dbf9786d0df158959d1c5356915f8e1f6e8d` and both commits' author and
   committer are the noreply identity above.
3. Sign both commits with C639016166787AC6 without changing trees or messages, for example
   `git checkout rev && git rebase --exec 'git commit --amend --no-edit --no-verify -S' origin/main`; check the tree
   hash again and `git log --show-signature origin/main..HEAD`.
4. `git push --force-with-lease=filecopy-crc-slice4-64k-chunks:97b92690cc274a8cd0407161711f7d854a051045 <fork>
   HEAD:filecopy-crc-slice4-64k-chunks`.
5. Replace the PR body with the prose step's text written from FACTS.md (nothing of the old body is kept). Title:
   FACTS.md section 8.
