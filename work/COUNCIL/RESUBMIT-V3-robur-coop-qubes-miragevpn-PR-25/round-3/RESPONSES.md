# Round 3 (prose, cut-only) responses (author of the text: Claude Fable 5.1 via prose_writer.py; lane: Claude Opus 5.5)

Body and title taken as the cut text, byte for byte: body.md = cut-body.md, title.txt = cut-title.txt. No fact restored, no word changed after the cut.

## Cuts (body.md)

1. DELETE ", for example a UDP answer larger than the tunnel MTU": accepted; the testing fold gives the reply sizes.
2. DELETE "Ping, small UDP, DNS and TCP work.": accepted; the testing fold and the After fold show the regression checks.
3. REPLACE the cause sentence: accepted; the cause stays ("ignores the reassembled packet ... passes each raw fragment separately to NAT").
4. REPLACE "This PR passes ...": accepted; it also clears the T6 self-reference warning.
5. REPLACE the capture clause: accepted, same observation.
6. REPLACE the build sentence: accepted, same facts (two Dockerfile builds, d984370d, matches the hash file).
7. REPLACE the tested-revision sentence: accepted, keeps f9fcab55 and the tree equality.

## Cuts (title.txt)

None.

## Reader

- Answers 1-4 and 7 match the intended reading (symptom, cause, fix, precedent in add_vif). No open point.
- Answer 5 (would check incomplete fragments wait, one NAT pass per packet, unfragmented traffic, hash reproduces): covered by the After fold (unfragmented ping, UDP, DNS, HTTP), the 3/3 intact results and the build fold; no text change.
- Answer 6 (skimmed the disclosure sentence): the disclosure always stays, per the round's instructions.

## Noted for the judge

The Testing and verification fold has six sentences plus the proof-link line, one more than the three-to-five target. Round 3 was the last allowed round and its cut text is taken unchanged, so I did not merge sentences after the round.
