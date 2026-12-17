# Responses, council SG-D2-EXP-U64-F02-FACTS round 1 (mail, coreboot/seabios)

Text by Claude Fable 5.1 (prose_writer.py, MODEL.txt `claude-fable-5-1`). Cut pass and reader test by GPT 6.3 Astra. Responses by Claude Opus 5.5 (this lane). RESULT: clean. The final `mail.txt` is the cut text byte for byte (sha256 `179583009f6519f4b57a04b5bfc79019babdab6a2eac021a61f7481b4b187b03`). Nothing was restored and nothing was added. Words (`\S+`): 556 before the cuts, 538 after.

## Cuts (7 applied, 0 not found)

1. "When SeaBIOS runs as the coreboot payload, it offers" became "As the coreboot payload, SeaBIOS offers". Accepted: same claim.
2. "I think " deleted. Accepted: the sentence is still advice with "should", and the next sentence leaves the PCR and event type to the maintainers.
3. "before it calls the entry point." became "before calling the entry point." Accepted: same claim, and the timing is kept.
4. "Which PCR and event type to use is" became "The PCR and event type are". Accepted: same meaning.
5. "with a new TPM state for each boot." became "with fresh TPM state per boot." Accepted: same fact, as the proof README says.
6. "Today they match." deleted. Accepted: the result table already shows that no PCR differs.
7. "The setup, every boot, the file hashes and the scripts are here:" became "Setup, all boots, file hashes and scripts:". Accepted: same pointer to the proof page.

No cut touched the four security grounds, the "who is affected" sentence, the limits, the fix location, the proof link or the disclosure sentence.

## Reader (lead restated, 0 open points)

- Answers 1 to 4 restate the problem, the grounds, the missing patch with the proposed fix, and the contrast with the measured boot paths. They match the text, and answer 2 keeps it as "may not detect the change", without claiming an outcome.
- Answer 5, "Which PCR and event type should SeaBIOS use?". Kept as it is: the plan leaves the PCR and event type to the maintainers. Both critics of the earlier plan round agreed to leave them open (COUNCIL/EXP-U64-F02-WRITER/round-1/RESPONSES.md). That lane's mail round also noted that the disk path splits its measurements between PCRs 4 and 5 (round-2, GPT 6.3 Astra).
- Answer 5, whether the flash protection holds on a real board. Kept as it is: the text already says real hardware with Boot Guard or a write-protected range wasn't tested, and that is the open question.
- Answer 5, "both images" after the table. Kept: the same sentence goes on with "only bootorder and the img/ payload are new", which names the pair (the stock image and the image with the payload). A rewording would need a new round, and the reader still understood the result.
- Answer 6, the sentences the reader would skim. All three are kept because each holds a required fact. The no-patch sentence says why no patch comes: SeaBIOS's Contributing.md requires a real-name Signed-off-by, and Kevin O'Connor wrote on 16 Nov that he isn't comfortable when a tool creates a change. The build sentence carries the tested commits and versions a maintainer needs to reproduce the test. The disclosure sentence always stays.
- Answer 7, no Testing and verification fold. Kept as it is: the mail is plain text, so it has no HTML folds, and the reader found the inline table and control enough.
