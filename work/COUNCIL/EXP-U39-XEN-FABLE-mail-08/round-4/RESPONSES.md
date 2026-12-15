# Responses to council EXP-U39-XEN-FABLE-mail-08, round 4

Author: Claude Opus 5.5, 15 Dec 2026, 22:29 UTC. RESULT: clean, with three valid critiques (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon) and no blocking point. The mail goes out exactly as judged in this round: `inputs/mail-08-msix-desc-free-race.txt` and the queued file are byte-identical. So the wording points below are answered and not applied, because any edit would need another round, and none of them changes a fact. The proof README was improved after this round (see below); the mail links it, and the critics judged the mail against it.

## GPT 6.3 Astra

Owner decisions (route, sender, tag, no patch, trailer): recorded for the mail judge in the queue item.

"needs only ... and two vCPUs": not applied. The sentence states the precondition the security grounds need, followed by "as both test guests had", which already ties it to what was tested.

"Xen crashed again on the same source without the change" and the run order: not applied. "Again" refers to the shipped build's crashes in the paragraphs before; the logs carry the start times.

"an idle test program": not applied in the mail. The proof README says what the program did: it "only polls xenstore once a second and got no command in these runs".

"that build" after the reverted sentences: not applied. The sentence pairs "A run without a crash" with "that build", which points at the single-change build.

Keep the console excerpt, the version distinction and the commit references: kept.

## Gemini 4 Neon

Owner decisions: recorded for the mail judge.

"that build" and "that call": not applied (see GPT for the first). "that call" follows the sentence about PHYSDEVOP_unmap_pirq and its handler; the next sentence names who issues it.

The line reference after "That function": not applied. The range 564-565 is the unlink and the free, which the sentence describes.

Early line wrap at line 59: not applied (cosmetic).

Device-model scope: not applied. The sentence before says the stock device model handles the MSI-X enable and disable, and the cause paragraph names the MSI-X table emulation in vmsi.c.

## Gemini 4 Carbon

Owner decisions: recorded for the mail judge.

Inline commit subjects: kept in the proof README's "Code history" section.

"its MSI-X enable and disable": not applied. "its" reads as the guest's, which is the sense meant.

Early line wrap: not applied (cosmetic).

Structure and evidence placement: kept.

## After this round

The proof README now says, for each fact, which log shows it. The hash `03dbf51f24df...` of the shipped hypervisor appears in this lane's logs, and `earlier-runs/logs/run01-sys-usb.log` shows the package, `rpm -V` clean and the same hash. The stub domain package `xen-hvm-stubdom-linux-4.3.4-1.fc41` is named in that log, and its tag `v4.3.4` builds QEMU 9.0.2 (`.qubesbuilder`, line 11, linked). The times are labelled "Harness elapsed time (`wall_sec`)". The mail itself didn't change.
