# Responses to council round 1, RESUBMIT-ISSUES-qi-2-11359 (author: Claude Fable 5.2)

Result of the round: blocking (GPT 6.3 Astra 2, Gemini 4 Neon 3, Claude Opus 5.5 1). Every point is answered; "accepted" changes are in the round-2 body.

## GPT 6.3 Astra

- B1 trace missing: accepted. One fold with log lines 33-53 (package, command line, `lspci` for both devices, boot messages). Its link goes to the proof folder at c654971 and names the file by its ending, because the style checker fails the body on the file name of the log: it reads `e2e-...` as a lab qube name.
- B2 release line and tested package: accepted. The release line names the R4.3 package in full. Additional information says the run used 4.4.1 built from a2ff2c3b and links the script at both commits (same blob 713908c6, source-excerpts.txt).
- NB1 summary: accepted, as suggested, with "Dom0" capitalised at the start.
- NB2 "nothing warns": accepted, dropped.
- NB3 device choice: accepted. Step 1 says how to choose, and steps 2 and 4 use placeholders.
- NB4 Actual lead-in: accepted in substance. The lead-in says which device shows `pciback`. The output keeps the full `lspci` blocks, because they are consecutive log lines.
- NB5 "Its first fold ...": accepted. "I ran this on a Qubes OS 4.3.2 dom0 in a VM ...".
- NB6 workaround limit: accepted, "with a fake `/sys/bus/pci`".
- NB7 headings, tag, omissions: no change.
- NB8 title and model line: the title is unchanged and recorded. The attribution record is given this round; the earlier review is `unknown` there and the line says so.

## Gemini 4 Neon

- B1 mutable `main`, unlinked equivalence: accepted. The commit is pinned and both versions of the file are linked.
- B2 "Its first fold", no permalink, "It was a ... dom0": accepted (as GPT B1 and NB5).
- B3 summary: accepted (as GPT NB1). Two sentences, short subjects, present tense, no invented name for the option.
- NB1 step names the option: accepted (step 2).
- NB2 Actual lead-in: accepted.
- NB3 cause clause: accepted. One sentence with a permalink to line 55, one on what the PR does.
- NB4 fake sysfs: accepted.
- NB5 "finding by unknown": rejected. `unknown` is the wording the lane brief sets.
- NB6 title: unchanged, recorded.

## Claude Opus 5.5

- B1 the example devices can stop dom0 from booting: accepted. The steps use placeholders, step 1 has a selection rule, and the addresses of the run stand above the output.
- NB1 raw-log link: accepted (see GPT B1 for its form).
- NB2 "has", "It": accepted, rewritten.
- NB3 `rd.qubes.hide_all_usb`: accepted. The fold intro says it, and the fold shows the command line.
- NB4 long subject: accepted.
- NB5 sentence 3 repeats: accepted, two sentences.
- NB6 cause pointer: accepted.
- NB7 Actual more specific: accepted.
- NB8 documented syntax: checked. qubes-doc at 43dfee9c doesn't mention `hide_pci` in any file (source-excerpts.txt), so there is no page to link and none that calls repeated options unsupported.
- NB9 earlier review `unknown`: accepted, "review by unknown (earlier review), ...".
- NB10 title warning: recorded.
