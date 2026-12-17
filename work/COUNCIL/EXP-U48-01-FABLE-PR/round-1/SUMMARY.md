# Council EXP-U48-01-FABLE-PR, round 1 (prose, fwupd/fwupd), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut pr-title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 34 s |
| reader pr-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |
| cut pr-body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 36 s |
| reader pr-body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## pr-title.txt

Cut text: `/srv/lanes/council/EXP-U48-01-FABLE-PR/round-1/cut-pr-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is about how fwupd handles metadata downloads on Qubes. It makes a PKCS#7 signature mandatory.

2. The title implies that unsigned metadata can currently be accepted. Who is affected and what happens as a result are not stated.

3. It requires a PKCS#7 signature on downloaded metadata.

4. Not stated.

5. Does fwupd verify the signature against a trusted key, or just check that a signature exists? Will existing Qubes remotes still work?

6. None. I read the entire title.

7. Yes. I'd want to see that unsigned metadata and invalid signatures are rejected, and that a normal metadata refresh still succeeds.

## pr-body.md

Cut text: `/srv/lanes/council/EXP-U48-01-FABLE-PR/round-1/cut-pr-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This is the case in every 2.1.x release and in `main`." WITH "This affects every 2.1.x release and `main`."
- REPLACE "I tested this on a Qubes OS 4.3.2 dom0: forged metadata with a checksum-only jcat file reached the trusted metadata directory, and a lab harness showed the forged image being staged." WITH "Forged metadata with a checksum-only jcat file reached dom0's trusted metadata directory. A harness staged the forged image."
- REPLACE "The daemon requires a signature, but it never sees the metadata on this path." WITH "The daemon requires a signature but never sees this metadata."
- REPLACE "The jcat-tool check stays, so this adds a check and replaces none." WITH "The jcat-tool check stays."
- REPLACE "The genuine runs need `--ignore-postquantum` on `main` and on this branch alike, because dom0 doesn't trust the post-quantum LVFS CA." WITH "Both `main` and this branch need `--ignore-postquantum` for genuine metadata because dom0 doesn't trust the post-quantum LVFS CA."
- REPLACE "No Heads hardware was available, so the real `update-heads` stops right after the metadata check." WITH "Without Heads hardware, the real `update-heads` stops after the metadata check."
- REPLACE "The new tests fail on `main` ("RuntimeError not raised"), pass here and fail again with the fix reverted." WITH "The new tests fail on `main`, pass here and fail again with the fix reverted."
- REPLACE "`TRUSTED` lines list what is in dom0's trusted metadata directory after the run; `95ec51ef...` is the forged file." WITH "`TRUSTED` lists dom0's trusted metadata after the run; `95ec51ef...` is the forged file."

### Reader

1. The upstream Qubes firmware updater can accept unsigned metadata from an untrusted UpdateVM. The fix makes dom0 verify the metadata’s signature independently, using the same approach as the Qubes OS packages.

2. Users of upstream fwupd 2.1.x and `main` are affected. A compromised UpdateVM can supply forged metadata that dom0 treats as trusted. The experimental `update-heads` command can then stage an untrusted firmware image for reboot. No firmware was flashed, and the Qubes OS R4.3 packages already have their own check.

3. Dom0 uses OpenSSL to verify the detached PKCS#7 signature over the exact metadata file against the LVFS CA. It retains the existing `jcat-tool` check.

4. `jcat-tool` can report success without verifying a signature, and this metadata bypasses the daemon’s signature requirement. The UpdateVM already exports the detached signature, and the Qubes OS packages already use this approach.

5. I’d check that the signature verification covers the exact file dom0 subsequently installs, that verification failures stop the update, and that genuine LVFS metadata still works. I’d also ask whether the downstream Qubes patch can be dropped once this ships.

6. I would have skimmed these sentences:

   > The jcat-tool check stays.

   > Written with AI assistance: Claude Opus 5.5 found the bug, wrote the patch, the tests and this text and ran the tests on a bare-metal Qubes OS 4.3.2 system, Gemini 4 Neon verified the finding, GPT 6.3 Astra reviewed the plan, the patch, the final tree and this text, and nothing was checked by hand.

7. Yes. I’d want to see which parts ran on a real Qubes system and which ran only in the harness, especially since the installed R4.3 packages already contain a fix. I’d also check the before-and-after results and the genuine metadata regression test.
