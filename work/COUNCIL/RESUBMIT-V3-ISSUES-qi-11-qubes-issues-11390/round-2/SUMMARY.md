# Council RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11390, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 29 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 26 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 2 | not stated: 2, 3 | 23 s |

RESULT: blocking (2 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11390/round-2/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "qubes-builderv2 signs checksums of files outside the build directory when a build info file names them. When it signs a component's `.buildinfo`, it doesn't check the file names listed under `Checksums-Sha256:`. It puts the checksum and size of each listed file into the signed file." WITH "qubes-builderv2 signs the checksum and size of every file listed under `Checksums-Sha256:` in a component's `.buildinfo` without checking the file names."
- REPLACE "If the list contains a name like `../outside.txt`, the signed `.buildinfo` carries the checksum and size of a file outside the build directory. This only happens when the `.buildinfo` lists such a name, and the build writes that file." WITH "This includes files outside the build directory only if the `.buildinfo` written by the build lists a name like `../outside.txt`."
- REPLACE "The script exits 0, and the signed list has `../outside.txt` with the checksum and size of that file." WITH "The script exits 0 and signs the checksum and size of `../outside.txt`."
- REPLACE "The result was the same when I ran `./qb package sign` end to end on a built component in the qubesos-ci container." WITH "I reproduced this end to end with `./qb package sign` on a built component in the qubesos-ci container."
- REPLACE "The script hashes `$dir/$name` for every name it reads from the file:" WITH "The script hashes `$dir/$name` for each listed name:"
- DELETE " and explains the fix"

### Reader

1. The RPM signing step in qubes-builderv2 trusts file names supplied by a component's `.buildinfo`. A relative path can make it sign the checksum and size of a file outside the build directory. No security impact was demonstrated.

2. People signing RPM builds can inadvertently sign metadata for unrelated files if the build lists paths outside its directory.

3. QubesOS/qubes-builderv2#272 rejects invalid file names and stops signing with an error.

4. The script constructs paths directly from the build directory and each listed name. Rejecting invalid names prevents it from hashing files outside that directory.

5. I'd check which names the patch accepts, whether legitimate RPM builds still sign successfully, and whether the proof covers both cases. `PROOF_URL` is still a placeholder.

6. “I don't know of a workaround.”  
   “Written with AI assistance: AI models found the bug, ran the steps outside Qubes OS and wrote this report, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Output” to compare the signed checksum with the independently calculated checksum of the outside file.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11390/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The issue concerns which files qubes-builderv2 signs checksums for. It can sign checksums for files outside the build directory.

2. The builder signs checksums for files outside the build directory. Who is affected is not stated.

3. Not stated.

4. Not stated.

5. How do files outside the build directory get included? Are any such files intentionally included? What prevents unintended files from being signed after the fix?

6. None.

7. Yes, if available. I'd want to see that the fix excludes unintended files while still signing all expected build outputs. No such section is visible here.
