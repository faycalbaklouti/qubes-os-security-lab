# Fact check for the cut round (from the proof page, logs/arm-T2-final-tampered-portage.log)

One clause in the testing fold is false as written: "... and a stage3 or Portage snapshot with one byte changed, and nothing was extracted." In the Portage case (arm T2) the real stage3 before it was verified and extracted as normal; only the changed snapshot was refused and not extracted. A cut that removes ", and nothing was extracted" (or narrows it to the refused files) makes the sentence true. Every other number and claim in the text is on the proof page.
