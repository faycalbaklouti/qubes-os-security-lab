# EXP-U17-ver-02-qubes-core-qrexec: held

Judge: JQ-EXP-U17-ver. Record written 2026-12-13T01:58:43Z. Planned title: "policy: restrict ValidateParser includes to policy dirs [sec:low]".

Status: held by orchestrator decision of 2026-12-13, awaiting patch revision and second-family code review. Basis: /srv/qubes-lab/runs/completion-20261212/EXP-U17-sec2/SUMMARY.md. That second review ran on google/gemini-4-neon after anthropic/claude-fable-5-2 declined, so it is incomplete. It found that the patch breaks local dom0 policy tools (qubes-global-config, qubes-policy-editor-gui) when existing policy uses !include-dir or an external !include, and it removed the security rating. A revision lane plus a Fable code review will re-queue this item. If it comes back without a security rating, rule 7g still applies: a non-security fix needs a user report before it goes upstream.

## Failed gates
- The second review downgraded the security claim (gate 2).
- The patch regresses dom0 policy tools (gate 2, maintainer view).
- As a non-security bug it has no user report (gate 1, rule 7g).

## Evidence
- /srv/qubes-lab/runs/completion-20261212/EXP-U17-sec2/SUMMARY.md (google/gemini-4-neon after Fable 5.2 declined, so it's an incomplete second review) downgrades the item to a bug with no security impact under default or common configurations. No shipped or common setup (default, sys-gui, sys-gui-gpu, sys-gui-vnc) delegates policy.Replace or policy.include.Replace to a qube, and the shipped include/admin-policy-rwx warns that policy write access already gives full control. The boundary exists only under a custom manual policy, which doesn't meet the claim bar. The lane's own live run also corrected the original claim: qubes-policy-admin runs as dom0's user with group qubes, not as root.
- The same review found that commit aa6f9c8d breaks qubes-global-config and qubes-policy-editor-gui for dom0 admins whose existing policy uses !include-dir, an external !include or a symlinked file. ValidateParser re-parses all of /etc/qubes/policy.d on every save, and doc/multifile-policy.markdown supports arbitrary include paths. Allowing is_dir only for policy.d/include also doesn't fit the usual layout.
- No open user report covers this. The nearest user issue, #9912 (policy editor validation of include files), is labelled "S: in progress", so someone else is working in the same area.
- Spacing: we have 5 open PRs in qubes-core-qrexec (#256, #257, #259, #261, #262), none opened in the last 24 hours.

## What would unblock it
- A user report of the problem, or a Fable 5.2 review that shows a real boundary in a common configuration.
- A reworked patch that bounds only newly submitted content (self.overrides) and leaves existing admin files alone, with tests and an end-to-end run showing qubes-global-config and qubes-policy-editor-gui still save with !include-dir present.
- Until then it stays in the tracker as defense-in-depth hardening.
