# Council RESUBMIT-V3-reynir-qubes-mirage-ssh-agent-PR-20-body, round 1 (prose, reynir/qubes-mirage-ssh-agent), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 46 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |
| cut title.txt: ai-gateway/gemini/gemini-4-neon | 0 cuts applied, 0 not found | - | - | 83 s |
| reader title.txt: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 103 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-reynir-qubes-mirage-ssh-agent-PR-20-body/round-1/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Since Qubes 4.1, qrexec passes a call without an argument as if it had an empty one. The command the unikernel gets is then `QUBESRPC qubes.SshAgent+ <source>` (QubesOS/qubes-core-qrexec@8462c4cb)." WITH "Since Qubes 4.1, qrexec sends `QUBESRPC qubes.SshAgent+ <source>` even without an argument (QubesOS/qubes-core-qrexec@8462c4cb)."
- REPLACE "The handler only accepted `QUBESRPC qubes.SshAgent ` with a space, so it refused all of them." WITH "The handler required a space after `qubes.SshAgent`."
- REPLACE "With this change the handler accepts the service name followed by `+` or by a space, so the old form that a raw `qrexec-client` call from dom0 sends still works." WITH "The handler now accepts `+` or a space after the service name. Raw `qrexec-client` calls from dom0 still use the space."
- REPLACE "Other services that share the prefix, such as `qubes.SshAgentOther`, are still refused." WITH "The handler still rejects other services with the same prefix."
- REPLACE "Because it uses `String.starts_with`, a command shorter than the prefix now gets `Wrong prefix`. Before, `String.sub` raised `Invalid_argument` on it." WITH "Commands shorter than the prefix now get `Wrong prefix` instead of raising `Invalid_argument`."
- REPLACE "This doesn't include the message length check from #19, so #19 stays open for that." WITH "#19 stays open for the missing message length check."
- REPLACE "On this branch, adding Ed25519 and RSA keys, signing after the key files were deleted, `ssh-add -d` and a call with an argument all worked, and the old form from dom0 still got an answer, while `qubes.SshAgentOther+` and `user:id` got `Wrong prefix`." WITH "This branch passed Ed25519 and RSA key addition, signing after key file deletion, `ssh-add -d`, a call with an argument and the old form from dom0. Both `qubes.SshAgentOther+` and `user:id` got `Wrong prefix`."
- REPLACE "Full logs are on the proof page: PROOF_URL" WITH "Full logs: PROOF_URL"

### Reader

1. The SSH agent rejects calls from qubes because Qubes 4.1 changed how qrexec formats service names. The fix accepts both the new format and the one still used by dom0.

2. Users running `ssh-add` in a qube on Qubes 4.1 or later get `communication with agent failed`. The unikernel logs `Wrong prefix` on every call.

3. The handler accepts either `+` or a space immediately after `qubes.SshAgent`. It still rejects other services with the same prefix and now rejects short commands without raising an exception.

4. Qrexec adds `+` even when there is no argument, while raw calls from dom0 still use a space. Checking the separator accommodates both without accepting unrelated service names.

5. Does accepting `+` also allow nonempty service arguments, and is that intended? I'd check that both call formats work, that malformed commands are rejected, and that a normal SSH signing request succeeds.

6. “Related to #19” repeats the earlier reference. I'd also skim “Written with AI assistance: AI models found the bug, wrote and reviewed the patch and this text, and ran the builds and tests on Qubes OS 4.3.2, with no step done by hand.”

7. Yes. I'd want to see whether the tests exercised the actual unikernel from both a qube and dom0, and whether they covered signing as well as listing keys.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-reynir-qubes-mirage-ssh-agent-PR-20-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The provided file contains only a single-line title (`Accept the Qubes 4.1+ service name [bug:mid]`), with no pull request body or collapsed sections. Looking at that title against the repository, where `unikernel.ml` currently matches a single hardcoded `QUBESRPC` prefix for `qubes.SshAgent`, this looks like a bug fix to make the unikernel accept the Qubes 4.1+ qrexec service name format. Nothing else about the failure, the exact service name format, or the implementation is in the text.

2. Not stated. The file is only the title line and does not say what fails today, how the failure looks, or which users are affected.

3. Not stated. Beyond the title's claim to accept the Qubes 4.1+ service name, the text does not say which files change, what exact command prefix or service name format is accepted, whether the older `qubes.SshAgent` format stays supported, or whether the systemd unit and README are updated.

4. Not stated.

5. Before merging, I would ask for an actual description and check the diff for several things:
   - What exact qrexec command string Qubes 4.1+ sends to the unikernel (for example, whether it appends a `+` or a service argument, or uses a different service name) and why the existing prefix check in `unikernel.ml` rejects it.
   - Whether `unikernel.ml` still accepts the pre-4.1 `qubes.SshAgent` command prefix for backwards compatibility, whether it safely handles commands shorter than the expected prefix (currently `String.sub` would raise `Invalid_argument`), and whether prefix matching avoids accepting unintended service names or malformed suffixes.
   - Whether `ssh-agent@.service` and `README.md` (which still point to `qubes.SshAgent` and the legacy `/etc/qubes-rpc/policy/qubes.SshAgent` policy path) need matching updates or remain compatible.
   - How the change was tested end to end on a real Qubes 4.1+ system with the built unikernel, an SSH client, and both valid and invalid qrexec service calls.

6. None. The file contains only the single title line (`Accept the Qubes 4.1+ service name [bug:mid]`), so there are no sentences I skimmed or would have skipped.

7. There is no "Testing and verification" section in the provided text because the file has only the title line. If one were present, I would open it before merging: changes to qrexec command-prefix handling in `unikernel.ml` are easy to get subtly wrong on real Qubes versions, so I would want to see evidence that the built unikernel was actually exercised against `qrexec-client-vm` on Qubes 4.1+ and that existing setups and rejected requests behave as expected.
