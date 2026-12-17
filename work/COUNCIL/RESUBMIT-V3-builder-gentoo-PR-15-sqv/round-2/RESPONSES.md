# Round 2 (patch, QubesOS/qubes-builder-gentoo#15): responses

Critic: GPT 6.3 Astra (`openai/gpt-6.3-astra`), 3 blocking and 7 non-blocking points. Author of the patch and of these answers: Claude Opus 5.5. The trees didn't change in this round, only the two commit messages. Commit 1 is now `64769af` (tree `0aada69`), commit 2 `ed999b0` (tree `0178146`). `git diff --shortstat main` is the same before and after: 3 files changed, 317 insertions(+), 432 deletions(-). The script part is 4 insertions and 11 deletions; the rest is the key file.

## Blocking

1. The verifier claim exceeds the evidence. Fixed in commit 2's message: "Unlike gpg, sqv rejects signatures from the expired key copies and, with Fedora's default policy, DSA-1024 signatures." Evidence: arm R3 (`sqv` with the 2020 file: "The primary key is not live, because: Expired on 2022-01-01") against arm R1 (`gpg` with the same file: "Good signature ... [expired]", exit 0), and `dsa1024-probe.log` (`sqv` exits 1, `gpg` exits 0).
2. The key provenance sentence names the wrong object. Fixed in commit 1's message: "unpacked from the distfile gentoo-release.asc.20260125.gz, whose SHA512 matches the Manifest in the Gentoo repository." The sha256 of the unpacked file is on the proof page (`keys-provenance.log`).
3. No end-to-end results. Done, and given to round 3 as context. Arms A1 to A7, T1 to T3, F1, R1 to R3, C1, L1 and L2 ran in the Fedora 42 executor image built from the patched qubes-builderv2, and `qb -t gentoo-minimal template prep` ran on `main` and on the final tree. The ShellCheck comparison is 9 findings on `main`, 9 on commit 1 and 6 on commit 2, with no new kind. The listing workaround is a separate test-only commit, used only by the two `qb` runs and absent from the branch (`git log main..HEAD` lists the two commits). The companion dependency goes into the PR body as `Requires: <builderv2 PR>`.

## Non-blocking

1. Attacker by role. Fixed: "A network attacker could make a Gentoo template build extract a stage3 tarball of their own as root."
2. Mechanism without an actor. Fixed: "The script verified the signature of the clearsigned .DIGESTS file, but took SHA512 lines from the whole file, so it accepted a hash line appended after the signed part."
3. GnuPG directory against the account's home. Fixed: "It also needs no GnuPG directory: in a new Fedora builder container, GnuPG 2.4 turns on keyboxd for root and then ignores the keyring option." Arm F1 shows it: "Specified keyrings are ignored due to option use-keyboxd", then "No public key".
4. Keep the detached check, messages, quoting and `--`. Agreed, no change.
5. One `GENTOO_KEYRING` assignment, no `readlink`, no helper. Agreed, no change.
6. Binhost, mirror protocol and listing stay out. Agreed, no change. The GnuPG settings stay for the binhost.
7. Two commits. Agreed. Both messages pass the checker with 0 failures and 0 warnings after this round's edits.
