# XEN-QI-W-15 lane notes

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-code-quality 2026-12-21T07:53Z

Model: this lane runs on Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`, provider anthropic). The writer gate moved it from Fable 5.2 to Opus 5.5 at 07:49:48Z (`family.note`).

## Fact sheet

`FACTS.md` is `XEN-QI-PRIO-20261221/FACTS-15.final.md`, copied unchanged: sha256 `53694982378a43db56834535ba62c9abae6506f9a993eac3a0793139c11b85b4` for the source, the aws2 copy and the lab-host copy. No other source was read (no proof page, log, source file, advisory or issue).

## Duplicate check (21 Dec, ~07:55Z)

- `tracker/docs/submissions.md` (356 lines, refreshed 04:05Z): no line matches `fred`, `eretu` or `page-fault addr`.
- `GITHUB-SNAPSHOT/INDEX.json` (taken 07:41Z): no title matches FRED or ERETU.
- JUDGE-QUEUE items, claimed, done, held, parked and prejudge: no `XEN-QI*` item yet. Two items mention FRED, and both are mails to security@xenproject.org, not qubes-issues posts: `EXP-U71-ver-fred-pv-ibpb-entry` (another FRED topic, IBPB on entry) and `EXP-U56-F01-WRITER-A2` (the patchless Xen security report that FACTS.md dates to 17 Dec). Neither covers a qubes-issues tracking issue.
- qubes-issues itself: the priority judge's search (FACTS.md, "Duplicate check") found only #11300 and #2442, both unrelated. The brief forbids a web search here, so I did not repeat it.

Result: no duplicate; go on.

## Writer run

`prose_writer.py --item XEN-QI-15-issue --kind issue` (no examples), task line from PLAN.md. `WRITER-OUT body.md model=claude-opus-5-5`; `/srv/prose-writer/XEN-QI-15-issue/MODEL.txt` says `claude-opus-5-5`. Draft sha256 `3c0e7824235f039d7dc8c17702ff79d0467423e3a72476c865117f696cc1c969` (572 words by `wc -w`).

## Author corrections before round 1 (Claude Opus 5.5, this lane)

Each one brings a sentence back to FACTS.md or fixes a style-check warning. The critic only cuts, so drift has to be fixed before the round.

1. "a compromised PV qube or stub domain" became "a PV qube or stub domain with a malicious kernel". The judge removed "after a QEMU compromise" as enough for the stub-domain attacker, and "a compromised stub domain" reads as exactly that. FACTS.md: "someone who controls the kernel of a PV domain (a PV qube or a stub domain)".
2. In the same sentence, "kernel and user-space addresses from dom0" became "kernel and user-space page-fault addresses of dom0", as in FACTS.md "What breaks for the user".
3. "It only gets faults that those domains took from ring 3 on that CPU" became "It only gets them from domains that entered Xen from ring 3 on that CPU" (FACTS.md, security grounds). The old wording seemed to contradict the 10 dom0 kernel addresses, since 64-bit PV kernels also run in ring 3.
4. "can see" became "can receive" (FACTS.md: "The guest receives"; the title says "can receive").
5. "so they are the domains that leak" became "so their addresses can leak": addresses leak, not domains, and "can" because only dom0 addresses were shown.
6. "That breaks domain isolation" became "This breaks ..." (W7: the antecedent is the previous main clause).
7. "staging (4d908c5ec8), stable-4.22 (59e7e39179) and stable-4.21 (5304bfb157)" became "staging at 4d908c5ec8, ..." (S11 WARN: three parentheticals in one sentence).

Style check on the corrected round-1 input (sha256 `33efd08e...3748`): 0 FAIL, 2 WARN (W11).

## Council round 1 (08:05-08:07Z)

Result: clean. Cut and reader for body.md and title.txt: openai/gpt-6.3-astra (council.py accepts an answer only when the actual model matches). 9 cuts applied to the body, NO EDITS on the title, and both readers restated the lead. Answers to every cut and reader point: `/srv/lanes/council/XEN-QI-15-issue/round-1/RESPONSES.md`, copied to the lab host's `COUNCIL/XEN-QI-15-issue/round-1/`.

I took the cut text and restored "The precondition is Xen 4.22 with FRED in use." word for word (it is a security ground). The style check on that text then gave 1 FAIL: `security-grounds` was missing what they control and what was shown. Cut 1 had turned "Someone who controls the kernel" into "with a malicious kernel", and cut 4 had turned "I showed the leak in the Bochs emulator" into "In Bochs ...". Restoring only original sentences would have meant undoing cuts 1, 4 and 5 (the duplicate counts, the repeated user sentence, and "kernel and user-space" lost from the opening). So I revised two sentences instead and ran round 2, as the brief allows for a blocked round:

- "An attacker who controls the kernel of an unprivileged 64-bit PV domain can receive kernel and user-space page-fault addresses of dom0 and other PV domains on the same physical CPU."
- "I showed the leak in the Bochs emulator with FRED on an Intel CPU model: the guest received dom0 addresses with both stock Xen 4.22.0 and the R4.4 development hypervisor."

The revision (sha256 `53bff8df...400c`) passes the style check with 0 FAIL and 2 WARN. Round 2 also gets `author-note-round2.md` as context, which lists the phrases that are required grounds or required by the brief.

## Council round 2 (08:13-08:16Z)

Result: clean. Cut and reader for body.md and title.txt: openai/gpt-6.3-astra. 6 cuts applied to the body, NO EDITS on the title, and both readers restated the lead. I took the cut text and reverted one cut ("This can be a qube switched to PV mode ..." back to "The PV domain can be ..."), because "This" right after the victims sentence hides the attacker-role ground. Every other cut stands. Answers: `/srv/lanes/council/XEN-QI-15-issue/round-2/RESPONSES.md`.

Final body sha256 `947204a3393871db39214cb08edd9ce7b59757de933c8f870200442b05f2bccd` (500 words by `wc -w`, 532 visible words by the checker). Title unchanged: `PV domain can receive other domains' page-fault addresses on R4.4 with FRED [sec:low]`.

## Final style check

`style-check --kind issue --repo QubesOS/qubes-issues --title "<title>" --sec body.md`: 0 failures, 2 warnings (`tmp/style-check-final.txt`).

- WARN W11 identifier_density, line 18, "It runs Xen in Bochs (commit 1a795b1c94c3, `wildcat_lake` model) with `scripts/bochs-xdom-run.sh`, ...": kept, because the brief requires the names of the commands the proof runs in Steps to reproduce, and they are a reference list for someone reproducing, not prose.
- WARN W11 identifier_density, line 18, "The tests are XTF PV guests plus a small dom0 program: `pv-ldt-return`, ...": kept for the same reason, and because the test names give "the four tests" under Workaround its referent.

INFO items, re-read: "isn't affected" (S3) has R4.3, the topic, as its subject. The heavy subject "An attacker who controls the kernel of an unprivileged 64-bit PV domain" (S2) is the QSB form for the attacker, and a shorter subject would drop what the attacker controls, which the security-grounds check needs. "This breaks domain isolation" (W7) points at the previous main clause, as W7 allows. "has no fix" (W3) is the plain idiom. "only the one-vCPU and two-vCPU tests" (S2) keeps the limit at the front of its sentence on purpose.
