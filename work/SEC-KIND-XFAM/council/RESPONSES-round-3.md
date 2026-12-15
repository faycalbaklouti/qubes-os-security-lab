# Round 3 responses (SEC-KIND-XFAM-grounds)

## anthropic/claude-fable-5-2
- B1 anchors with backslashes: accepted. Each manifest now has a raw `anchor` field, cut before any quote character (#11382: "`anti-evil-maid` checks `[[ "; #11387: "`eclass/qubes.eclass` loops over `git tag --points-at="), and `insert_after` refers to it instead of quoting it. Checked on the decoded strings: all 27 anchors and all replacements occur exactly once in the raw bodies.
- Non-blocking, accepted: #11392's last sentence deleted; #102 Caveat wording ("prints the key that signed HEAD, so a user who compares its fingerprint with the published one sees the foreign key"); dispvm-fetch#1 lead-in for the fold replaced; #11387 Expected behavior list updated (iproute2 instead of python-daemon) and the long sentence split; #20 "The default policy asks first, and the prompt doesn't show the URL." and "each without arguments"; #1015/#11372 grounds reworded (condition first, untrusted content as the actor); #714 reason split; onion-grater#15 item 4 now states the bug; #16 grounds shortened; Gentoo "older signed version of a Qubes package" and "versions the Qubes developers signed"; builder-gentoo#15 "needs only a position on the network path of the build, and no signing key"; #543 replacement "Not tried: a hand-edited backup."; #715 duplicate sentence removed in the same edit; win-idd-driver#11 Shown shortened with "(run below)"; split-ssh#3 uses the #11396 wording; mirage#239 names the Fedora stand-in. Records: `changes_from_sweep` no longer carries insertion instructions; the rework list is on disk (REWORK.md, copied into SUMMARY.md).
- Firewall items stay at "access past a rule", as you note, with the data-leaks doc in mind.

## openai/gpt-6.3-astra
- B1 #11387 references: accepted ("QubesOS/qubes-gentoo#41" in both places; sentence split).
- B2 #20 @dispvm wording: accepted by dropping the disposable clause; the paragraph says the default policy asks first and the prompt doesn't show the URL.
- B3 #11363 "There the request has to end with a NUL byte.": deleted; the step keeps the NUL-terminated request that ran live.
- B4 #11364 document comparison: deleted.
- B5 onion-grater#16 exception: accepted; the result sentence names it (B visiting an onion that A had fetched itself before `SIGNAL NEWNYM`).
- B6 Gentoo publication claims: accepted. "the last published one" removed; the R4.3 claim links both R4.3 listings (templates-community and templates-community-testing, checked 14 Dec).
- Non-blocking: accepted the scope-sentence rewording for Windows ("the tools are optional"), "with permission to use the agent", #714 comparison sentence, #543 subject shortened, dispvm-fetch "have mode `0644`", AEM label sentence on #11382, mirage "time out or fail" and "has no uplink for its own lookups", #715 Shown subject. Kept: #10's title wording (only the tag changes; the paragraph says "an unrelated qube"), "NetVM" in #11387 (the issue's own term), and the list placement exceptions as you suggest.

## ai-gateway/gemini/gemini-4-neon
- B1 dispvm-fetch#1 dangling lead-in: accepted (it now labels the fold as the earlier non-dom0 harness).
- B2 #11387 Expected behavior and run-on: accepted (list updated; the replacement split into short sentences that separate the ebuild change from what the live test built and saw).
- B3 #20 count: accepted ("started Calculator with two requests and `cmd.exe` with a third ... refused all three", as in the PR's table).
- B4 onion-grater#15 item 4: accepted (one present-tense clause, no patch history, no second #16 mention).
- B5 #11392 "That fix ...": deleted; the limit stays in #102's Caveat.
- Non-blocking: accepted the #714 "rules that its firewall qube enforces for it", the Windows scope sentence, #715 duplicate removed and Shown subject changed, #11364 drops the duplicated prompt clause, #1015 "came back" instead of "got", split-ssh subject shortened, #102/#11392 subject untangled and "install.sh prints", builder-gentoo "unsigned SHA512 line" and "rejected that `.DIGESTS`", AEM "the dom0 directory that the symlink points to" and "deleted a file and wrote sealed blobs", win-idd-driver wording ("opened a shell", "received a PNG", no "above"), mirage referents, #543 subject and replacement, dispvm-fetch#2 active subject and "wrote nothing", #16 single "below", #11363 "There" sentence deleted. Kept "`6fc6741`" out of win-idd-driver#11 (the Shown now says "before the fix ... (run below)").
