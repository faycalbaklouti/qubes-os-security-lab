# RESUBMIT-V3-antievilmaid: SUMMARY

Writer model: Claude Opus 5.5 (anthropic/claude-opus-5-5). The lane transcript (aws2 /srv/lanes/RESUBMIT-V3-antievilmaid/out.jsonl)
has 350 assistant messages, all claude-opus-5-5, no refusal fallback. The prose_writer.py session was also claude-opus-5-5.

| PR | keep or rewrite | commits | diff vs main before -> after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-antievilmaid#49](https://github.com/QubesOS/qubes-antievilmaid/pull/49) | rewrite (old code by Gemini 4 Neon; duplicated label rule; out-of-scope hardening) | 3: Extract validlabel() function / Refuse AEM media labels the installer could not have set / Don't sync through a symlinked aem directory | 5 files +23 -6 -> 4 files +22 -5 | no unit tests in the repository; CI shellcheck 0.11.0 passes on each commit; end-to-end stock vs branch in a Fedora 41 / swtpm VM; reverted arm = main tree, payload identical to the signed stock RPM | proof-for-publish/QubesOS__qubes-antievilmaid__49-rework/ | JUDGE-QUEUE/items/RESUBMIT-V3-antievilmaid-PR-49.json (pr-revision, tree 0ff15432, head f5cca706) |

Duplicate check: no other PR or issue of ours covers this (docs/submissions.md lists #49 and its issue #11382; #50 is about
GRUB version sorting). Not a duplicate.

## Council record
- COUNCIL/RESUBMIT-V3-antievilmaid-PR-49: round 1 plan (blocking 5, answered, option B), round 2 patch (blocking 2:
  seal check added, run finished), round 3 shape on tree 0ff154328969cb1f9e15ae09154f8e9efe1f1522: clean, verdict ship.
- COUNCIL/RESUBMIT-V3-antievilmaid-PR-49-body: prose round 1 (13 cuts; verb fix, first person removed, disclosure line
  without model names after the cut), prose round 2 on that exact text (7 cuts, clean). Final body and title are the
  round-2 cut files byte for byte. Every round has RESPONSES.md.
- Critic in every round: GPT 6.3 Astra (another family than the author).

## Model per step
| step | model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB) |
| verification | 12 Dec run unknown (RESUBMIT-ATTRIB); 16 Dec run Claude Opus 5.5 (this lane) |
| code | Claude Opus 5.5 (this lane; no line of the Gemini 4 Neon head reused) |
| review | Claude Fable 5.2 and Gemini 4 Carbon (earlier head); GPT 6.3 Astra (plan, patch, shape, prose rounds) |
| text | Claude Opus 5.5 (prose_writer.py), cuts by GPT 6.3 Astra; commit messages and proof README by Claude Opus 5.5 |
| kind judgement | Claude Opus 5.5 (SEC-KIND-XFAM, 14 Dec): stays [bug:mid] |

## style-check
- commit messages (3): 0 failures, 0 warnings. Branch --kind shape: 0 failures, 0 warnings (tree 0ff15432).
- proof README --kind issue: 0 failures, 0 warnings.
- body --kind pr-body: 0 failures, 2 warnings (S6 long_sentence, W11 identifier_density, line 1, "At boot, a stick
  labelled `aem/../../../lib` makes seal write the freshness token to /var/lib/secret.fre."). Kept: the label and the
  path are the facts the sentence gives, and it is one proposition. Visible length 250 words (repository median 16):
  information only; it covers three commits.

## For the judge
- Publish the proof folder, replace PROOF_URL in body.md with the permalink of its README.md, then force-push the
  bundle (signed), then set title and body. The PR had no review or comment, so there is no reply.
- The run is a Fedora 41 VM with a software TPM. Not tested: TXT/tboot, Xen boot, hardware TPM, booting from the stick.
  The two bare-metal hosts have TPM 2.0 but no USB stick and are shared, so the lane didn't take TPM ownership or switch
  them to tboot. The PR stays open (not draft) as before unless the judge decides otherwise.
- Harness fix during the run: the first stock attempt lacked xxd in the guest (tpm-setup rc=127); it was reset and rerun
  from clean overlays; only the rerun is published.

## Follow-ups (tracker, not submitted)
- PR-49/SLOT-GLOB-NOTE.md: every new AEM media gets freshness slot 0 (quoted glob in assignslottosuffix()); seen again
  on 16 Dec on both packages ("aem.c/tpm-freshness-slot=0 aem/tpm-freshness-slot=0").
- anti-evil-maid-install's "keep old label unless overridden explicitly" branch never runs (LABEL_SUFFIX is always set).
- Issue #11382's Expected section lists mount options and symlink rules beyond what the issue reports; trim it in an
  issue-edit if the orchestrator wants it.

## VMs
The test container rv3-aemvm and all images (overlays, sticks, base image) were removed from the lab host at 06:05 UTC.
