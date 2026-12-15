# Responses to council round 7 (mail), EXP-U33-F01

Round 7 reviewed `inputs/mail-r7.txt` (Claude Fable 5.2, revised by Claude Opus 5.5) and ended `RESULT: clean`: GPT 6.3 Astra and Gemini 4 Neon "ready after the non-blocking changes", Gemini 4 Carbon "ready", no blocking points. I took most of the non-blocking points, so the text changed; round 8 reviews the changed text `mail-r8.txt` (sha256 `628cdbc8fa187df228001ce20abf4d602809cee7b12a9e4c6a8c6b6e13281417`, written by Claude Opus 5.5). If round 8 isn't clean, the round-7 text is the one to send, unchanged.

Size: 1,196 visible words in round 7; round 8 is about the same (two sentences added, one count removed). Mechanical check on `mail-r8.txt`: 0 failures, 1 warning (S6 on the one-line `Models used:` disclosure).

## GPT 6.3 Astra

- The opening read as if the XenStore change alone moves memory. Fixed: "The backend can trigger this by raising "sector-size" in XenStore while the disk is connected."
- The 20,495 count appears in paragraph 2 and in the scan. Fixed: paragraph 2 keeps the cross-process observation ("One of the seven extra pages matched a buffer of another process."), and the legend now explains `other_nonzero`, so the count is read from the scan line. Neon asked for the same in round 6.
- "Windows learns the new size only when it next reads the capacity" goes beyond the logs. Fixed with the code-based statement: "xenvbd doesn't notify StorPort of the change. The next capacity request returns the new sector size." The observed write follows it.
- The build sentence was long. Fixed: "I built db1af4dede92 with the EWDK, once unmodified and once with all three changes. The test build has a connection-time version of change 1: it reads the sizes whenever the state is XENVBD_PREPARED, ..."
- Wrap the `Models used:` line at clause boundaries. Rejected: `style-check --kind mail` fails a wrapped disclosure with 16 failures, one for each model name on a continuation line ("model names go only in the model line and the disclosure"). Checked in this session on a scratch copy. The line stays unwrapped; it is shorter now because "status checks by GPT 6.3 Astra" is gone (those checks produced no part of the text, and GPT 6.3 Astra is named for its reviews).
- Subject, recipients, framing, the build distinctions and the Linux comparison. Kept.

## Gemini 4 Neon

- "the disk grow from 64 to 96 MiB" had no antecedent. Fixed: "In an online resize of a disk from 64 to 96 MiB, Windows saw the new size after a rescan, and data written beyond the old end read back correctly."
- The code walk was one long paragraph. Fixed: it is split before the sentence on `TargetReadWrite()`.
- Mixed tenses in the legend. Fixed: "trigger_bytes counts the bytes that the test writes, ..."
- The partial-build paragraph didn't say whether those builds leaked. Fixed: "In both builds, the scan found no bytes that the test hadn't written in the ranges it checks." This is the proof page's statement for the reference change, complete or partial.

## Gemini 4 Carbon

- The read side of the code walk reads like an observation. Fixed: "I know the read side only from the code." The next paragraph gives what the runs showed for reads.
- Present tense instead of "Windows still sized the write in 512-byte blocks". Rejected: GPT showed in rounds 5 and 7 that the logs don't establish when Windows switches, so the mail states the code (the next capacity request returns the new size) and the one observation (this write was sized in 512-byte blocks).
- Cut the unmodified rebuild, the partial builds and the diff pointer (optional). Rejected, for the reasons in rounds 5 and 6: the unmodified EWDK build shows that the result comes from the change, the partial builds are the measured reason for change 1, and the diff sentence says what the file is for.
- The disclosure line. Kept on one line, shorter now (see GPT).
