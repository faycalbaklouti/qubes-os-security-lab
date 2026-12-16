# Council RESUBMIT-V3-builderv2-PR-272-prose, round 1 (prose, QubesOS/qubes-builderv2), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-draft.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 42 s |
| reader body-draft.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-draft.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-builderv2-PR-272-prose/round-1/cut-body-draft.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The build executor, for example a disposable, writes the buildinfo, and the signing host reads it later. If the buildinfo lists a name like `../../../host-secret.txt`, the signing host hashes that file and signs its SHA-256 and size into the buildinfo." WITH "If the build executor lists `../../../host-secret.txt` in the buildinfo, the signing host hashes that file and signs its SHA-256 and size into the buildinfo."
- REPLACE "This happens because `update-rpmbuildinfo` hashes every name in `Checksums-Sha256` as `$dir/$name` without checking it." WITH "`update-rpmbuildinfo` hashes every name in `Checksums-Sha256` as `$dir/$name` without checking it."
- REPLACE "With this change, the script refuses the whole buildinfo if a listed name contains `/` or is `..`." WITH "The script now rejects the whole buildinfo if a listed name contains `/` or is `..`."
- REPLACE "RPM signing happens in an earlier step and doesn't change." WITH "RPM signing still happens earlier."
- REPLACE "The check runs before the hashing loop. That loop sits in a pipe to gpg, so an error inside it doesn't stop the script." WITH "The check precedes the hashing loop because errors in the loop's pipe to gpg don't stop the script."
- REPLACE "Listed files still don't have to exist, as on `main`. Mock can build packages that copy-out skips, such as `dummy-psu-debugsource`." WITH "Listed files needn't exist because copy-out can skip packages mock built, such as `dummy-psu-debugsource`."
- REPLACE "I ran this in the `qubesos-ci:latest` container (Fedora 45) with the local executor." WITH "I used `qubesos-ci:latest` (Fedora 45) with the local executor, not a disposable."
- REPLACE "I built example-advanced and dummy-psu for host-fc41 with `main`, then ran `./qb package sign` on copies of the artifacts, once with `main` and once with this branch." WITH "I built example-advanced and dummy-psu for host-fc41 on `main`, then ran `./qb package sign` on artifact copies with both branches."
- REPLACE "When I added a `../(...)/host-secret.txt` or `..` line to a real buildinfo, `main` signed the entry (rc=0). With this change the sign stage failed and the buildinfo wasn't signed (rc=1)." WITH "When I added `../(...)/host-secret.txt` or `..` to a real buildinfo, `main` signed the entry (rc=0), but this branch failed the sign stage without signing the buildinfo (rc=1)."
- REPLACE "Normal use behaves the same with both: dummy-psu as built signs, and sign, sign again and publish exit 0, with all 10 published RPMs and `repomd.xml.asc` verifying." WITH "On both branches, dummy-psu signs as built, signing twice and publishing exit 0, and all 10 published RPMs and `repomd.xml.asc` verify."
- DELETE "I didn't test with a Qubes disposable as executor."

### Reader

1. An untrusted build executor can get the signing host to sign the checksum and size of a file outside the build directory. The change rejects buildinfo entries that can redirect the signing host to another directory.

2. The signing host trusts file names supplied by the build executor. A malicious executor can make it hash a file the host can read and include that file's SHA-256 and size in the signed buildinfo.

3. `update-rpmbuildinfo` rejects the entire buildinfo before hashing if any listed name contains `/` or equals `..`. It exits with status 1, failing the sign stage. RPMs have already been signed at that point.

4. Validation must happen before the hashing loop because the pipeline to GPG masks errors in the loop. Requiring every listed file to exist would break legitimate builds where copy-out skips some packages.

5. Can a symlink in the build directory still point outside it? I'd also check that an invalid entry late in the list prevents signing the entire buildinfo and that legitimate builds with missing packages still pass.

6. “Normal builds don't list such names.”

   “Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests in the qubesos-ci container, with nothing checked by hand.”

7. Yes. I'd want to see the signed buildinfo before the fix, confirm that the same input produces no signed buildinfo afterward, and see a successful build with a missing package.
