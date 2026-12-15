# SEC-KIND-SWEEP-20261214-QubesOS-qubes-core-agent-linux-712: edited in place (judge JQ-SECKIND-11350, senpi child st_01a274aa, Claude Opus 5.5, 2026-12-14)

- Target: https://github.com/QubesOS/qubes-core-agent-linux/pull/712 (pull request). One REST PATCH of title and body; GitHub `updated_at` 2026-12-14T14:45:56Z. No comment posted, nothing posted on Matrix.
- Title before: `archlinux: remediate leaked pacman master key on upgrade [bug:high]`
- Title after: `archlinux: remediate leaked pacman master key on upgrade [sec:high]` (only the tag changed)
- Inserted: a new paragraph right after paragraph 1 ("Published Arch templates ship the pacman master secret key on disk, ... (QubesOS/qubes-issues#6242)."). No existing sentence changed; nobody had quoted any sentence of this body.
- Check right before the PATCH (API, 14:45 UTC): open; title, body, labels, body edit history, comments and reviews identical to the 13:24 UTC snapshot; no new rename or label event by anyone.
- Read-back right after (API): title and body identical to the intended text. Unified diff against the pre-edit body: 2 added lines (a blank line and the paragraph), 0 removed. Independent re-read: no labels, 1 comment (codecov) unchanged, no reviews; the only new timeline event is our own rename.
- Logged in ACTIONS.md (2026-12-14 14:45 UTC line).
- Read-back evidence: aws:/srv/qubes-lab/runs/completion-20261212/JQ-SECKIND-11350/READBACK-712.json (diff included).

## Inserted text (as posted, byte-identical to the council's round 5 artifact)
~~~~markdown
Security grounds: an attacker who controls one of the template's update mirrors can [compromise the template and every qube based on it](https://github.com/QubesOS/qubes-builder-archlinux/blob/02f6d3b47785f9bb79a0ccab7f2cb507cc016f39/template_archlinux/arch-chroot-lite#L22-L24), because pacman accepts packages signed with the key copied from the public template RPM. A system is affected only if it has a community Arch template built since `qubes-builder-archlinux` [`f077e5e`](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd) (January 2021), or a clone or StandaloneVM made from one. Shown: from a test repository with `SigLevel = Required`, pacman in the published R4.3 template on Qubes OS 4.3.2 installed a package signed with the copied key (QubesOS/qubes-issues#11350).
~~~~

## Why this is sec and stays high
The key that pacman ultimately trusts in these templates is in the public template RPM, so an attacker who controls an update mirror can get a package of their choice installed as root in the template, and with it into every qube based on it. Maintainers labelled QubesOS/qubes-issues#11350 `security` and `P: major` (andrewdavidwong, 2026-12-09). marmarek's "community templates are not covered by security support, so there will be no QSB for this one. But (if correct) this definitely want fixing." rules out a QSB, not the kind. The earlier `bug` tag came from a judge that read lack of security support as lack of impact (SEC-KIND-SWEEP-20261214/ROOT-CAUSE.md). The issue and its two fix PRs share the tag.

## Claims and where a reader sees them (D6 row 9a)
- Attacker "who controls one of the template's update mirrors": the security team's attacker for this class (QSB-122 line 48). The default mirror is HTTPS (`04_install_qubes.sh` line 30), and QSB-122 lines 83-84 say HTTPS by default rules out the man-in-the-middle path.
- "compromise the template and every qube based on it": linked to `arch-chroot-lite` lines 22-24 at 02f6d3b, the project's own comment on this key directory ("Anyone with access to the files in it can compromise the built TemplateVM and all VMs based on it").
- "pacman accepts packages signed with the key copied from the public template RPM": #11350 Brief summary and Actual behavior (a package signed with an unrelated key was refused).
- Scope "built since f077e5e (January 2021), or a clone or standalone made from one": the linked commit page (4 Jan 2021; merged with QubesOS/qubes-builder-archlinux#52 on 6 Jan 2021), #11350's cause sentence, Antiz96's confirmation of the regression, #11350's first comment and #712 paragraph 2 (clones and StandaloneVMs).
- Shown: the same #11350 result, which this PR links in the sentence itself and in "Related to QubesOS/qubes-issues#11350". The PR's own results (sibling AppVM accepted a forged signature; key removed after the upgrade) stay in its Verification table.

## Council record (skill qubes-submission-council)
- PLAN.md with options A (the sweep's drafted paragraphs), B (one D4.1 paragraph per item) and C (retitle only), trade-offs, maintainers' preference with evidence, and a decision record after every round: aws:/srv/qubes-lab/runs/completion-20261212/JQ-SECKIND-11350/PLAN.md
- Rounds (aws:/srv/qubes-lab/runs/completion-20261212/COUNCIL/JQ-SECKIND-11350/round-N/, each with PROMPT.md, the critiques, SUMMARY.md and RESPONSES.md; the same on aws2 under /srv/lanes/council/JQ-SECKIND-11350/):
  - round 1, plan: incomplete, 0 valid critiques. Every critic stopped 14-30 s in with only its opening line, at the same moment (13:25:58-13:26:00 UTC) as the critics of two other councils on aws2; a replay at 13:27 ran normally. Not counted; the plan was rerun unchanged.
  - round 2, plan: blocking, 8 points (GPT 2, Gemini 4, Fable 2); all answered, option B chosen by all three critics.
  - round 3, prose: blocking, 2 points (GPT); answered.
  - round 4, prose: blocking, 2 points (Gemini); answered.
  - round 5, prose: clean, 0 blocking points, all three critics "ready". The posted paragraph is byte-identical to the round 5 artifact.
- Writer: Claude Opus 5.5 (this judge). Critics: GPT 6.3 Astra (openai/gpt-6.3-astra, max), Gemini 4 Neon (ai-gateway/gemini/gemini-4-neon, xhigh) and Claude Fable 5.2 (anthropic/claude-fable-5-2, max) in rounds 2-5; round 1 also tried Gemini 4 Carbon. Each critic's session transcript on aws2 (/root/.omo/agent/sessions, 16 sessions) shows only its own model: no refusal fallback.
- The sweep's drafted paragraph in the manifest was not used: it named interception of mirror traffic (HTTPS stops that; the default mirror is https://mirrors.kernel.org/), an AppVM attacker with no way to deliver a package, and "All 8 published ... templates", which is not on #11350 or its proof (D6 row 9a).

## Follow-ups (not done here: the brief limits this edit to the tag and one inserted paragraph)
1. `Models used:` line on all three bodies (user rule of 14 Dec; ~/AGENTS.md: existing items get it in the rework, from the lane and council records). This edit's own part: text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2.
2. #712 paragraph 1 still frames the threat as an AppVM signing for sibling AppVMs, next to the grounds that name the mirror; align it in the rework (and use the glossary terms there). After the insertion, `f077e5e` appears in two adjacent paragraphs of #712; keep it in the grounds and drop it from paragraph 2.
3. #11350: "Other published builds were not checked" is stale against #712's container runs over all 8 published RPMs; Additional information doesn't link #712; the title keeps a component prefix past 70 characters (this edit changed only the tag).
4. #83 and #712 bodies use headings and bullet lists against their repositories' norms. #83's Verification says "full R4.3 template builds" while its proof says the full RPM build was not re-run; #712's "14 container scenarios covering all 8 published template RPMs" is not on #712's proof page (D6 row 9a). Both PR commits still carry `Co-authored-by: sisyphus-dev-ai`.
5. Council tool: the host-wide critic stop at 13:25:58-13:26:00 UTC on aws2 (three councils, no OOM or kill in the journal) has no known cause yet.
