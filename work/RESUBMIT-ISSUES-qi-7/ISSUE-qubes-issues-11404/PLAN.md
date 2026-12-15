# Plan: body of QubesOS/qubes-issues#11404

Author: anthropic/claude-fable-5-2. Title, unchanged: "installer: fresh R4.3 installs trust the devel and community-templates RPM keys in dom0 [sec:mid]".
State: open; labels C: installer, security, P: default, needs diagnosis, affects-4.3. No comments. Our PRs: QubesOS/qubes-anaconda#42 (new installs) and QubesOS/qubes-qubes-release#38 (existing installs), both open and not reviewed; QubesOS/qubes-core-admin-linux#254 is "Related to" this issue and was reworked on 14 Dec to the design marmarek proposed there (dom0 checks updates only against the keys of the enabled repositories).

## Problem
The security grounds of the posted body are spread over the summary and Additional information, and the limits of the attacker come late. The fold holds four runs, of which three test the fixes and belong to the PRs. The visible text doesn't say that the update test ran on a dom0 whose keys were imported by hand with the command the installer runs.

## Facts and where each goes (V visible, F fold, L link only, X dropped)
- V grounds, as the whole Brief summary:
  - attacker and what they control: a compromised UpdateVM, which decides what it hands to dom0 as an update;
  - boundary and effect: dom0 accepts any update package signed by a key in its RPM database, so it accepts development builds as normal updates;
  - precondition and how common: a fresh install from the R4.3.2 ISO, nothing opted in; the installer imports the devel host key and the R4.3 community templates key, which no dom0 repository uses;
  - limits: the UpdateVM can't sign anything; it can only pick among builds signed with those keys;
  - shown: on an R4.3.2 dom0 that has both keys, `qubes-dom0-update --downloadonly` accepted a devel build of `qubes-rpm-oxide` that the UpdateVM sent and listed it as an upgrade. It wasn't installed (the one untested item).
- V steps (4): list the keys; fetch a devel build in the UpdateVM; bind-mount a two-line script over the download script; run the update.
- V differences of my run, right under the steps: step 1 ran on a bare-metal install; steps 2 to 4 ran on a second R4.3.2 dom0 in KVM, where the same five keys had been imported with the command the installer runs; paths simplified.
- V expected: dom0 has only the keys its repository files name, and it refuses the devel build.
- V actual: the key list (5 lines) and the accepted build (4 lines).
- V cause: the post-script of the installer runs `rpm --import /etc/pki/rpm-gpg/*` (permalink to 50-qubes.ks at the commit of v41.35-3), and `qubes-release` ships both key files in that directory. #8632 fixed the same glob in `qubes-release` (commit b2387d6, "import only keys included in this package instead of all of them"); the installer still imports every file.
- V fixes: the two PRs, and #254 as related.
- V workaround: remove both keys (two commands); keep the devel key if `qubes-repo-devel` was installed on purpose; `qvm-template` doesn't use the RPM database of dom0.
- F the stock run only (package versions, the update output, the signature line), 32 lines; the host line and the download listing are cut and the summary says so.
- L test record and logs: the proof folder (tracker 77910208).
- X the runs with the patched package and the opt-in case (PR #38 has them); the import timestamps as an argument; the description of the fixes.

## Options
A. The grounds are the Brief summary, written like the Impact of a QSB (attacker as subject, effect, limits, what was shown); a short pointer for the rest; one fold with the stock run.
B. A one-line summary, then a paragraph labelled "Security grounds:".
C. As A, without the workaround.

Trade-offs: B is the PR form; an issue has the template headings and no place for a label. C leaves users of affected installs without the two commands until a fix ships.

## Which one the maintainers would prefer: A
- SECURITY-WRITING.md s.2 and s.4: the attacker is the subject ("A malicious qube", "An attacker who controls an update mirror", QSB-122), limits are as precise as the impact, no severity words.
- ISSUES.md s.7: security reports that worked put the effect in one plain sentence, and maintainers ask for the grounds when they are missing (https://github.com/QubesOS/qubes-issues/issues/9044).
- qubes-description-quality D3.2: a workaround goes under Additional information.
- https://github.com/QubesOS/qubes-issues/issues/11250: the unverified step is marked as untested.

## Model line
Finding by Claude Fable 5.2, verification by Claude Opus 5.5 and Gemini 4 Carbon, review by Claude Opus 5.5 (record) and this council's critics, text by Claude Fable 5.2.

## Choice
A.

## Decision after round 1 (Claude Opus 5.5, 15 Dec)
Round 1: incomplete, one valid critique (GPT 6.3 Astra, 3 blocking). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11404/round-1/RESPONSES.md.
- A stays, with the four grounds first in Brief summary, narrowed to what was shown: one devel-signed build accepted in download-only mode, not installed.
- #8632 is "a similar wildcard import" (another glob); core-admin-linux#254 is named as related without a description.
- Expected names its source (the package's import list since #8632); the KVM key import is in the first person.

## Decision after round 2 (Claude Opus 5.5, 15 Dec)
Round 2: blocking (GPT 6.3 Astra 1, Gemini 4 Carbon 3). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11404/round-2/RESPONSES.md.
- The checks after the update are their own step (5), and the excerpt says which lines the test script added.
- Expected rests on the R4.3-6 import list; #8632 is history in Additional information only.
- The summary names where the update test ran; the workaround's template sentence has its permalink.

## Decision after round 3 (Claude Opus 5.5, 15 Dec)
Round 3: blocking (GPT 6.3 Astra 1; Gemini 4 Neon 0). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11404/round-3/RESPONSES.md.
- The template sentence says only how qvm-template checks signatures.
- Step 3 makes the script executable; step 4 lists the build, step 5 shows it; the fold summary names the tail of 12 lines; the systems are named by fresh install and second dom0.
- Round 4 is the last regular round; open blocking points after it go to one arbiter round.

## Decision after round 4 (Claude Opus 5.5, 15 Dec)
Round 4: clean (GPT 6.3 Astra 0, Gemini 4 Carbon 0; Gemini 4 Neon empty). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11404/round-4/RESPONSES.md. No point applied: round 4 is the last regular round and both valid critics accept the text as written. The text of round 4 is final.
