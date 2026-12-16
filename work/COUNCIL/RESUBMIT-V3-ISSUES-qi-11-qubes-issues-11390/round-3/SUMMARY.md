# Council RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11390, round 3 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 27 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11390/round-3/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "qubes-builderv2 can sign checksums of files outside the build directory. It signs the checksum and size of every file listed under `Checksums-Sha256:` in a component's `.buildinfo` without checking the names. A file outside the build directory is included when the `.buildinfo` written by the build lists a name like `../outside.txt`." WITH "qubes-builderv2 signs the checksum and size of every file listed under `Checksums-Sha256:` in a component's `.buildinfo` without checking the names. If the build writes `../outside.txt` there, this includes a file outside the build directory."
- REPLACE "You need gpg, and `$key` set to a signing key." WITH "You need gpg and a signing key in `$key`."
- REPLACE "I ran these steps outside Qubes OS on 16 Dec, using the stock script at 12fc331." WITH "I ran the stock script outside Qubes OS on 16 Dec."
- REPLACE "I reproduced this end to end with `./qb package sign` on a built component in the qubesos-ci container." WITH "`./qb package sign` did the same on a built component in the qubesos-ci container."
- REPLACE "With that PR applied, `./qb package sign` fails with" WITH "With the fix, `./qb package sign` fails with"

### Reader

1. The RPM signing script trusts filenames supplied by a component’s `.buildinfo` file. It can therefore sign the checksum and size of a file outside the build directory. No security impact was demonstrated.

2. Anyone signing an RPM component with such a `.buildinfo` entry gets a successful signature covering an unintended file.

3. QubesOS/qubes-builderv2#272 rejects invalid filenames and stops signing with an error.

4. The script constructs each path from the build directory and the supplied filename. Rejecting invalid names prevents it from hashing files outside that directory.

5. I’d check which filenames the fix accepts, whether legitimate builds still sign successfully, and whether symlinks can still lead outside the build directory. The proof link is also still a placeholder.

6. “You need gpg and a signing key in `$key`.”

   “I don't know of a workaround.”

   “Written with AI assistance: AI models found the bug, ran the steps outside Qubes OS and wrote this report, with nothing checked by hand.”

7. There’s no “Testing and verification” section. I’d open “Output” to compare the signed checksum with the independently calculated checksum of the outside file.
