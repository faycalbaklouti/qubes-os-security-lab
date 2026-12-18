# REV-1046-BEN-20261218 notes

Writer: Claude Opus 5.5 (anthropic/claude-opus-5-5, lane.conf; Fable unavailable at start, family.note).
Task: answer ben-grande's review of QubesOS/qubes-core-admin#1046 (issuecomment 7837353740, 18 Dec 10:14 UTC):
tables rendered as code, R4.3 and R4.4 numbers side by side, reply. Maintainer priority. No code change.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-18T10:25Z
guide read: qubes-core-admin 2026-12-18T10:25Z (references/repos/qubes-core-admin.md)

## Inputs (10:25-10:35 UTC)
- Live body of #1046 (REST, 10:3x UTC) equals the lane body.final.md of PERF-QUBESD-STARTUP-20261217 with PROOF_URL
  filled (diff: only the proof link line). Head f191e17f304bcb18e9dd80d31a338938b06d11e4. No review objects; one
  codecov comment and ben's comment.
- git ls-remote 10:3x UTC: main fb2b66d8, release4.3 d092db8b (both unchanged since the earlier lane).
- GitHub POST /markdown (gfm, context QubesOS/qubes-core-admin) on the live body: 1 <table> (the Testing table);
  3 <pre> blocks. Two of them hold Markdown tables: the folds "Restart and load in qubesd, nested Qubes OS 4.4"
  and "Load of qubes.xml, bare metal Qubes OS 4.3.2" paste the output of summarize.py (which prints Markdown
  tables and ## headings) inside a ``` fence, so GitHub shows three tables as code. The blank line after each
  </summary> is present; the fence is the only cause.
