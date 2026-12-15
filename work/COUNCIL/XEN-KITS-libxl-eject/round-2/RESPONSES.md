# XEN-KITS-libxl-eject, answers to round 2

Author of the answers and the revised mail: Claude Opus 5.5, 2026-12-15. Valid critiques: GPT 6.3 Astra and
Gemini 4 Neon. Gemini 4 Carbon returned only an opening line without the review sections and counts as not done.

New evidence for round 3 is in `evidence-libxl-eject.md`, section "Added for round 3": the stable comparison, the XSA
commits with their subjects, the path through libxl_cdrom_insert() read at staging 217b999d4264 with lines, and the
checks the 13 December build added.

## Gemini 4 Neon

Blocking:
1. Path through libxl_cdrom_insert(): accepted, after checking each step in the code. The mail now says a guest would
   need a "dev" node holding the name of its CD-ROM drive, and that the node has to exist before xl enables the
   event. Then libxl_cdrom_insert() would keep the guest-chosen backend domid. It would write the type and an empty
   params node of the drive as dom0 under the backend path of that domain, and store the disk with that domid in
   the saved domain configuration. The callback range starts at line 44. The list adds libxl__device_from_disk()
   (253), the writes (1371, 1580) and the saved configuration (1575). "new medium" is gone: for an eject event the
   medium is empty.

Non-blocking:
- stable-4.17, architecture and participle: stable-4.17 to stable-4.22 is accepted, with evidence. The architecture
  is rejected: libxl and xl are common tools code, and the emulated CD-ROM drive is an HVM feature, which the opening
  names.
- 62b4d4769ca3 subject and bare-hash opener: accepted.
- libvirt and Qubes OS claim: accepted ("Neither the libvirt libxl driver I checked nor Qubes OS enables this
  event."; VERDICTS.md records both checks).
- "my tracker" and dates: "my tracker on GitHub" is accepted. Years are rejected: the Date header carries the year,
  and xen-devel mails give day and month.
- Extra checks of the 13 December build: accepted ("also added checks on the device name and the backend path").
- Heavy subjects: partly accepted ("An HVM guest kernel can crash the xl process in dom0 that monitors the guest.").
- "This undoes": accepted ("The bug undoes part of two XSA fixes.").
- "From the code, this is what happens.": accepted (deleted; the unrun path keeps its "From the code").
- Past-tense run inside the code paragraph: accepted ("On 13 December I checked the event through the libxl API:
  ...").
- Remaining polish: devid 5632 is explained as the device number of hdc; ownership stays as stated once in
  paragraph 1.

## GPT 6.3 Astra

Blocking:
1. Stable range: accepted, as Neon above, with evidence.
2. Predictions about the unrun path: partly accepted. The paragraph is marked "From the code", uses "would", and ends
   "I haven't run this path, and I haven't established what a guest can do with these writes." The trace itself
   stays: Neon blocked because it was missing and wrong, and Xen's AGENTS.md asks a report to trace the path from the
   entry point to the operation, with file, function and line. That is the maintainers' stated preference, so it
   decides this disagreement. The claims about what the guest gains are removed.

Non-blocking:
- Route, subject and format: kept.
- Heavy opening subject: accepted.
- Toolstack statement: accepted.
- "This undoes" and the history: accepted (commit subjects are kept, since Xen cites commits that way).
- Public sentence: accepted ("I published the finding and the logs of its first runs ... on 13 December.").
- Intro sentence and the API check: accepted.
- Source revision placement: kept (the code list is at the end of the code paragraph, and the scope sentence comes
  after the fix).
- "Every run killed the monitor.": accepted ("Every run without the fix killed the monitor.").
- "A fix has to make the event read": accepted ("A fix has to make libxl read ...").
- Link sentence: kept.
- Models used: kept on one line.
