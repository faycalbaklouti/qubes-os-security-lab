# Responses to the stalled first attempt of round 3: EXP-U52-ver-qubes-air-sshproxy-bypass

Writer: Claude Opus 5.5, revising Claude Fable 5.2's text. The first attempt of round 3 (record in `round-3-stalled/`) delivered one critique, by openai/gpt-6.3-astra (1 blocking point), before it stalled; see `STALLED.md` there. The text that round 3 now judges carries the changes below.

## Blocking

1. The text compared a denial for one RemoteVM with a direct call that named another. In the live run `remote-dev2` lacked the `remote-zone` tag, so the test policy's RemoteVM rules didn't apply to it, and the comparison didn't hold for the same target. Fixed: the opening no longer says that dom0 allows the direct call "also for services it denies when they are addressed to the RemoteVM", and paragraph 4 no longer says "although the file denies that service for RemoteVMs". The opening now rests on the demonstrated case, the skipped prompt for Exec. Paragraph 4 now reads: "A second direct call, for `qubes.VMRootShell` on another RemoteVM, reached the stub too. Both direct calls reached it in runs 1 and 3. In run 2, without the direct allow rule in the test policy, dom0 refused both (exit 126), and Ping addressed to `remote-dev1` still reached the transport."

## Non-blocking

1. Title and priority. Kept.
2. The subject of the opening sentence. Fixed: "A compromised local qube tagged for remote work can skip the dom0 prompt for Exec on a RemoteVM by calling the SSH transport service on the relay directly. It controls the argument of its own call, which names the RemoteVM and the service. dom0 allows that call without asking, while Exec addressed to the RemoteVM needs a confirmation." The tag name is in the setup paragraph, so the first sentence names no code (the checker's lead rule).
3. The readme sentence. Fixed with your wording, and the link to the qubes-salt-config SSH policy (lines 8-10) supports the second sentence.
4. "I reproduced the local half". Fixed: "I tested this on Qubes OS 4.3.2: under a hand-written test policy, both direct calls of the test reached the SSH transport script on the relay." The stub and the remote host's own policy stay in the next two sentences.
5. The expected sentence. Fixed: "I expected dom0 to refuse the direct call. For Exec addressed to the RemoteVM, the policy asks for confirmation."
6. "qrexec 4.3 makes no second call". Fixed: "qrexec 4.3 checks the policy once, for the original call to the RemoteVM. It takes the rewritten service name from the answer and runs that service on the relay." Both permalinks kept.
7. The fix paragraph. Fixed: "With line 68 removed, the policy parser of qrexec 4.3.15 refused both direct calls on the shipped file. Its decisions for the three calls addressed to `remote-dev1` stayed the same." Note `[C1]` is now among the comments that need the same correction.
8. The closing question. Fixed: "The security controls document lists deleting or hardening the SSH transport as an open decision. Do you plan to keep it?"
9. Evidence placement. Kept.
10. Publication and disclosure. Kept; the model line names Claude Opus 5.5 as a writer too.

## Choice

1A to 4A, as planned: separate issues in the repositories that own the policies, the SSH issue without a PR, and the direct question about keeping SSH.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line.
