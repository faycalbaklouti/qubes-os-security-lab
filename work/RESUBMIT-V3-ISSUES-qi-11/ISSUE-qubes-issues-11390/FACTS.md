# Facts: QubesOS/qubes-issues#11390 (in-place edit of our open issue)

Kind and priority: bug:low. Template: Minor bug report, the six headings exactly.
Title (new): qubes-builderv2 signs checksums of files outside the build directory [bug:low]
Qubes OS release line: R4.3 (qubes-builderv2 12fc331)

- What the user sees: when qubes-builderv2 signs a component's `.buildinfo`, it puts the checksum and size of every file name listed under `Checksums-Sha256:` into the signed file without checking the name. A name like `../outside.txt` makes the signed `.buildinfo` carry the checksum and size of a file outside the build directory.
- Who hits it: only a `.buildinfo` that lists such a name; the build writes that file. No security impact was shown; say only that.
- Steps (run as written on 16 Dec, outside Qubes OS, against the stock script; needs gpg and a signing key `$key`):
  1. git clone https://github.com/QubesOS/qubes-builderv2   (12fc331 was used)
  2. mkdir -p t/build && echo "a file outside the build directory" > t/outside.txt
  3. printf 'Format: 0.2-rpm\nChecksums-Sha256:\n 0 0 ../outside.txt\n' > t/build/x.buildinfo
  4. qubes-builderv2/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo t/build/x.buildinfo gpg $key
  5. sed -n "/^Signed-Checksums-Sha256:/,/^-----BEGIN PGP SIGNATURE/p" t/build/x.buildinfo ; sha256sum t/outside.txt
- Expected: names outside the build directory aren't hashed, so `../outside.txt` isn't in the signed list.
- Actual (observed): the script exits 0, and `Signed-Checksums-Sha256:` lists `fbde0fa45482eca315207ca8d896f306386c4ecba580c8ed2094f36e9947294b 35 ../outside.txt`, the checksum and size of `t/outside.txt`.
- The same happened end to end with `./qb package sign` on a built component in the qubesos-ci container (on the PR's proof page).
- Cause: https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo#L47-L50 hashes `$dir/$name` for each name read from the file.
- Fix: our open PR QubesOS/qubes-builderv2#272 rejects such names (with it, `./qb package sign` fails with `ERROR: invalid file name in buildinfo: ...`). The PR carries the explanation; the issue stays short and points to it.
- Workaround: none.
- Proof page (the run of these steps; it links the end-to-end PR record): PROOF_URL
- The one fold, verbatim lines (keep exactly):
  $ qubes-builderv2/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo t/build/x.buildinfo gpg $key
  (exit code: 0)
  $ sed -n "/^Signed-Checksums-Sha256:/,/^-----BEGIN PGP SIGNATURE/p" t/build/x.buildinfo
  Signed-Checksums-Sha256:
   fbde0fa45482eca315207ca8d896f306386c4ecba580c8ed2094f36e9947294b 35 ../outside.txt
  -----BEGIN PGP SIGNATURE-----
  $ sha256sum t/outside.txt; stat -c %s t/outside.txt
  fbde0fa45482eca315207ca8d896f306386c4ecba580c8ed2094f36e9947294b  t/outside.txt
  35
- Disclosure sentence (exact, last line): Written with AI assistance: AI models found the bug, ran the steps outside Qubes OS and wrote this report, with nothing checked by hand.
