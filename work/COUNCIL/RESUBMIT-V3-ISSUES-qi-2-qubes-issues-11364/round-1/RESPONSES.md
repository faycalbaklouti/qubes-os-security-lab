# RESPONSES, 11364 prose round 1

- All 8 cuts taken (cut-body.md), with these changes:
  - The cut of the fold note added the lab prefix `l7-` to the visible text. It goes back to the earlier wording, so no lab identifier is visible.
  - The test-run cut dropped "I tested", the grounds fact for what was shown. It now reads "Reproduced on ...:".
  - style-check warned that the lead's first sentence named code. The lead now starts in plain words ("A compromised qube can run commands in a Windows qube by sending it a batch file or a program to open."), and the service name moves to sentence 2.
- Reader answer 3 ("what does the change do: not stated"): "The fix is discussed in ...#21." is replaced by what the PR does now (fixes the temporary path, stops received programs and scripts from running). It also says the maintainer's review there is still settling how documents keep opening in their usual applications (omeg, 14 Dec). No design detail is given.
- Reader answer 6: the `main`/`v4.2.2` sentence moves into the release line (affected releases). The first Linux sentence is cut, and the #715 pointer stays as one sentence. The temporary-directory bug stays, because the quoted Expected sentence names it. The disclosure stays.
- The Expected sentence quoted by Atrate is unchanged, byte for byte.
