# Council FINDINGS-EXP-U37-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 23 cuts applied, 0 not found | - | - | 49 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 47 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U37-A2/round-1/cut-docs-prose.patch` (23 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "SecureDrop Workstation is a project of the Freedom of the Press Foundation that runs on Qubes OS." WITH "SecureDrop Workstation is the Freedom of the Press Foundation's project for Qubes OS."
- REPLACE "This page is not a Qubes Security Bulletin, and the rating is this tracker's own." WITH "This isn't a Qubes Security Bulletin. The rating is this tracker's."
- REPLACE "The [proof page][proof] has the setup, every run, the changes made for the test and what wasn't tested. The other findings of the same audit are on its [audit notes][notes]." WITH "The [proof page][proof] covers the setup, every run, test changes and limitations. The [audit notes][notes] cover the other findings."
- REPLACE "The audit installed SecureDrop Workstation on Qubes OS 4.3 and checked it from inside its qubes." WITH "The audit checked SecureDrop Workstation from inside its qubes on Qubes OS 4.3."
- DELETE "One finding is a security issue."
- REPLACE "The other five findings have no security impact, and one of them was already open upstream." WITH "The other five findings have no security impact. One was already open upstream."
- REPLACE "A verifier re-checked every finding, partly in its own test lab. These pages follow it where the two disagree." WITH "A verifier checked every finding, partly in its own lab. Its results take precedence here."
- REPLACE "The source-key finding was already open upstream, although the first run had found nothing in its search." WITH "The first run missed the existing upstream source-key issue."
- REPLACE "The verifier's lab logs for findings 01 to 03 were lost before publication. For those findings these pages publish the logs of the first run, and they give the results of the verifier from its notes. The verifier's logs of the USB finding survive in full." WITH "The verifier's logs for findings 01 to 03 were lost before publication. These pages use the first run's logs and the verifier's notes for those findings. The verifier's USB logs survive in full."
- REPLACE "It stays in this tracker, because non-security bugs found by code reading go to this tracker first." WITH "It stays here because non-security bugs found by code reading go to this tracker first."
- REPLACE "The `qubes-core-agent-linux` commit is the source read for the side finding." WITH "The side finding uses the `qubes-core-agent-linux` commit above."
- REPLACE "The verdicts and the reasons are on the [audit notes][notes]." WITH "The [audit notes][notes] explain the verdicts."
- REPLACE "a throwaway submission key and throwaway onion values, and no SecureDrop server" WITH "a throwaway submission key and onion values, no SecureDrop server"
- REPLACE "The same call, run again" WITH "The same call repeated"
- REPLACE "A network check that returns bytes that aren't UTF-8" WITH "A network check returning invalid UTF-8"
- REPLACE "The updater through its window. A later audit ran it, see its [live checks][u58]." WITH "The updater through its window. See the later audit's [live checks][u58]."
- REPLACE "The logs are as the runs printed them, with these changes:" WITH "The logs retain the original output except for these changes:"
- REPLACE "the names of five qubes and one policy file that belong to other tests on the same system" WITH "five qube names and one policy filename from other tests on the same system"
- REPLACE "Names with `u37` or `U37` come from the internal name of the audit and stay as they were." WITH "Names containing `u37` or `U37` retain the audit's internal name."
- DELETE "The run used SecureDrop's policy files, its attach service and a template built with its steps."
- REPLACE "KSM was on at the KVM host and off in dom0. No result here depends on memory, and the one timing problem, a late key release, is described in the next section." WITH "KSM was on at the KVM host and off in dom0. No result depends on memory. The only timing problem was a late key release."
- REPLACE "The audit's first run on a full install from `make dev-all` didn't get this far." WITH "The first run used a full install from `make dev-all`."
- REPLACE "The scripts that emulated the device and typed the keys aren't published here. The logs show what they did." WITH "The logs record what the unpublished device and typing scripts did."

### Reader

1. This documents an audit of SecureDrop Workstation on Qubes OS 4.3.2. The main finding is that a USB drive with a keyboard function gained root in the qube that handles journalists' exports in a lab test. The audit also records five other findings and a related Qubes configuration bug.

2. Journalists using SecureDrop Workstation could lose control of their export qube when someone plugs in an untrusted USB device or compromises `sys-usb`. The full installation test confirmed that keyboard input reached the export qube, but didn't demonstrate root access there. Access to exported files or passphrases wasn't tested.

3. The change adds an advisory, audit notes and two proof pages. It documents the evidence, limitations, precautions and a possible fix. It doesn't change SecureDrop itself.

4. The separate advisory gives affected users the information they need without making them read the entire audit. The proof pages distinguish what the tests demonstrated from what remains unverified. The text doesn't explicitly explain the choice of document structure.

5. I'd ask:
   - Does the advisory's headline accurately reflect the difference between the lab result and the full installation result?
   - Why does the advisory say an enabled service alone establishes that a system is affected when it also describes other necessary conditions?
   - Do the surviving logs support every finding marked confirmed, particularly those whose independent verification logs were lost?
   - Has SecureDrop received the private report requested by its security policy?
   - Do all the proof links resolve, including those pointing to the later audit?

6. I'd have skimmed or skipped these sentences:

   - “That qube is `sd-devices`.” (Both occurrences.)
   - “SecureDrop Workstation is the Freedom of the Press Foundation's project for Qubes OS.”
   - “The rating is this tracker's.”
   - “A verifier checked every finding, partly in its own lab.”
   - “Its results take precedence here.”
   - “The first run missed the existing upstream source-key issue.”
   - “The advisory has the state.”
   - “Our earlier reports to this project, securedrop-workstation#2070 and #2071, are about export paths with spaces in another tool.”
   - “Both commits were the heads of `main` on 14 December 2026.”
   - “No result here depends on timing or memory.”
   - “Names containing `u37` or `U37` retain the audit's internal name.”
   - “The verifier's runs above replace that verdict.”
   - “The logs are unchanged from the runs.”

7. Yes. I'd want to establish exactly which result came from the full installation before accepting the headline claim. There's no collapsed “Testing and verification” section in the supplied text, so I'd open the USB proof page and the linked repeat instead.
