# RESPONSES, 11364 prose round 3 (RESULT: clean)

- The cut text is taken, with three restorations of required facts:
  - The Expected sentence goes back word for word: "Executable and script types are refused rather than executed, and accepted files are placed inside their temporary directory." Atrate quoted it in a comment on the issue (https://github.com/QubesOS/qubes-issues/issues/11364#issuecomment-7585539791), and a quoted sentence is never rewritten.
  - The cut "In the test, `payload.bat` sent from a Fedora qube ran in Windows 11." removed what was shown and where (a security ground). It now reads "Reproduced on bare-metal Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 in Windows 11: `payload.bat` sent from a Fedora qube ran, wrote the `whoami` output to a marker file and started Calculator." That is one sentence, where round 2 had two.
  - "The service writes files beside the temporary directory" follows the Linux sentence, so without "same" it could be read as the Linux service. It goes back to "The same service writes files beside the new temporary directory".
- Reader answer 6: the QubesOS/qubes-core-agent-linux#715 pointer stays (a related issue, D3.7), and so does the proof-page sentence (the required proof link).
