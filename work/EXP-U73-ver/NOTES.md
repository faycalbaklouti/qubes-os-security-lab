# EXP-U73-ver lane notes

- Model: anthropic/claude-opus-5-5 (max) for the whole lane; refusal fallback chain was claude-opus-5-5, claude-fable-5-1, gpt-6.3-astra and was never used (`raw/model-mix.txt`).
- Session host: aws2 (qubes-lab-aws2). Lane output synced to aws:/srv/qubes-lab/runs/completion-20261212/EXP-U73-ver/.
- Skills read before writing publishable text: qubes-description-quality, clear-human-communication (2026-12-17T04:25Z). qubes-code-quality was not needed: no patch was written.
- Rules read: /srv/lanes/rules/EXP-RULES.md, PROOF-RULES.md, CLARITY-RULES.md, BRIEF.md (lab and lock sections), ISSUE-FIX-RULES.md section 3, JUDGE-QUEUE/README.md.
- Hosts and boot ids:
  - aws (lane dir host): boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88.
  - aws2 (harness host): boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636 (recorded in every harness JSON line).
  - perf3bm (bare metal, KSM 0, Xen 4.19.6-7): dom0 boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd; gateway qube c9fc1e22-8179-468d-9b18-ed85e9cda0d1, workstation qube 9301efe3-e815-49ca-80af-255c0240c683.
  - perf2bm: only the clock correction (boot_id e9a577f1-113b-43c8-89f9-a1968ce39ff8, after another lane's 03:50Z reboot to Xen 4.19.6-9).
- aws3, aws4 and their nested labs did not answer from aws2 (ssh timeouts), so the bare-metal host and a container harness were used instead.
- Style-check WARN answers: both proof READMEs keep `Models used:` because they are the proof pages the rule points to; all four tracker notes pass with 0 warnings.
- Comment-checker hook hits during the lane were on the finder's copied harness, on copies of my lab scripts (short ownership headers kept so a shared-host operator knows the file's lane and log), and one false positive (the closing `"""` of an f-string holding torrc text).
