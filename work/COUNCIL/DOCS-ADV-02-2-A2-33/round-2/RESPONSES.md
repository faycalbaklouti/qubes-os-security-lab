# Page 33, round 2 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Accepted with a change: REPLACE "In the opt-in split-ssh tool, a compromised client qube can lock or wipe the SSH agent of the vault for every other client, or add a key ...", applied as "With opt-in split-ssh, a compromised client qube can lock or wipe the vault's SSH agent for every other client, or add a key to it.". "to it" stays, so the sentence says where the key goes.
1. Accepted: DELETE "The vault exposes the whole agent protocol to its clients.".
2. Rejected: REPLACE "This audit reports the Fedora vault bug upstream as a security issue:". The sentence says whose rating this is. The page sits in the outside-threat-model folder, so the reader needs to know that this audit rates the bug as a security issue and reported it upstream with that tag.
3. Rejected: REPLACE "This page is here because split-ssh is opt-in. The other findings are not shown to be security vulnerabilities under the Qubes threat model.". The first sentence tells the reader why a page with a `[sec:mid]` item sits in this folder, and the second keeps the plain statement the brief asks for.
4. Rejected: DELETE "| Workaround | `ask` rules for `qubes.SshAgent`, and a separate vault per security domain |". Every page of this folder ends its status table with a Workaround row, so readers can compare pages at a glance.
5. Accepted: REPLACE "A compromised client in a shared vault can remove all identities or lock the agent, which denies SSH authentication to every other client...".
6. Accepted: REPLACE "The script loads the key without its options at every service start, including automatic starts at vault boot.".
7. Accepted: REPLACE "`qvm-convert-pdf --password=...` skips re-encrypting the output if a compromised disposable replies with a `VIDEO ` header, and saves an ...".
8. Accepted: REPLACE "Three more bugs were reported on 12 December 2026 after end-to-end tests of the shipped and patched packages:".
9. Rejected: REPLACE "This was reproduced live, and only the title field was tested.". The cut leaves a fragment joined by a semicolon (S6).
10. Rejected: REPLACE "That lookup fix was unit-tested, not tested against a live `qubesd`.". The sentence names what was not tested, a live `qubesd`, which keeps the evidence tier exact.
11. Rejected: REPLACE "The last command shows your `qubes.SshAgent` rules: an `allow` rule lets a client use the vault's agent without a prompt.". The sentence tells the reader which command's output to read.
12. Accepted: REPLACE "The check covered split-ssh and the PDF and image converters among other components, with standalone harnesses and static analysis.".
13. Rejected: REPLACE "On 12 December 2026 the page added the status of the newer reports.". The cut turns the sentence into a date label with a colon; the full sentence reads more easily.
14. Accepted: REPLACE "The first patch review was the round-1 `gemini-4-carbon` review, and `05-gemini` verified the GStreamer odd-dimension check.".

## Reader

The reader restated the lead. Answer 5: (a) The linked split-ssh patch is the older one, which forces `ssh-agent -P ""`. The paragraph on its behaviour change now says that only its filter was posted upstream, and links the upstream table. (b) The revision: the body of qubes-app-linux-split-ssh#3 (snapshot of 17 December 2026) reports a live test on Qubes OS 4.3.2. Keys with `-c`, `-h github.com` and a linked `-c` option file were refused, the plain key signed, and a mode-000 or dangling option file stopped `split-ssh reload` and the service. The option-file section now says this. (c) The package name: the check queried `qubes-app-linux-split-ssh`, which is the repository's name. The shipped package is `qubes-split-ssh`: the openQA package list and our template install logs show `qubes-split-ssh-1.1.0-1.fc44.noarch`, and the patch edits `debian/qubes-split-ssh.install`. The check now queries `qubes-split-ssh`.

## Other changes after this round

The three changes under answer 5, and the bold label "Behaviour change:" turned into a plain sentence. This round was clean, so it is the last one for this page.
