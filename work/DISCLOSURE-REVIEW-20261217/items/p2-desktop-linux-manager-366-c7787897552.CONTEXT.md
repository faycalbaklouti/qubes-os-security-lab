# Context: disclosure-only edit of a posted comment

The artifact is a comment we already posted (https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366#issuecomment-7787897552), with one change: its last line, the AI disclosure sentence.
before: Written with AI assistance (Claude Fable 5.1 wrote the two commits and ran the tests, Claude Opus 5.5 drafted this comment, GPT 6.3 Astra cut it for length).
after:  Written with AI assistance (Claude Fable 5.1 wrote the two commits and ran the tests, GPT 6.3 Astra reviewed the commits, Claude Opus 5.5 drafted this comment, GPT 6.3 Astra cut it for length).
The rest of the text is byte-identical to what was posted and already had its cut-only round before posting. This edit only changes the disclosure sentence. A cut elsewhere won't be applied. Please still report anything wrong or unclear.
The disclosure now names the model of another family that reviewed the code change the comment reports. The record of that review is in EVIDENCE.md.
