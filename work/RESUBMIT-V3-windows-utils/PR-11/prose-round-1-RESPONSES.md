# Prose round 1 responses (author Claude Opus 5.5)

Result: clean, 14 cuts by GPT 6.3 Astra, reader report with no open points. The final text is the cut text with these restorations:

1. "On the first read, the reader thread impersonates the client" restored to "When the reader thread reads data from a client it has no token for yet, it impersonates the client": after the shape round the code no longer promises a first-read capture (a failed attempt is retried on the next read); the cut sentence stated something false.
2. "A PID can be reused after `qrexec-client-vm.exe` exits..." restored to "Identifying the client by process ID wouldn't work: `qrexec-client-vm.exe` exits right after writing its request, and a PID can be reused.": the cut dropped which option was rejected, so the sentence no longer said why.
3. Reader answer 6: "The library closes its own copy along with the client's other resources." deleted (no required fact). The disclosure sentence stays but is rewritten without model names, which style-check allows only on the proof page (FAIL model-name), and without the semicolon (S6).
4. Reader answer 7 (which tests exercised the library alone): the fold already says the stock agent run and the regression checks used only this DLL; no change.
