# XEN-KITS-libxl-eject, answers to round 3

Author of the answers and the revised mail: Claude Opus 5.5, 2026-12-15. Round 3 was incomplete: GPT 6.3 Astra gave
the only valid critique (2 blocking points). Gemini 4 Neon and Gemini 4 Carbon timed out (900 s) and count as not
done. The revision answers every Astra point, so round 4 judges a changed text.

New evidence for round 4 is in `evidence-libxl-eject.md`, section "Added for round 4". It has the commit ids checked
with git, the stub-domain watch (libxl_disk.c:95-98), and the node permissions of both 15 December guests.

## GPT 6.3 Astra

Blocking:
1. Stub-domain ownership and "I saw this": accepted. The source is in the evidence now: libxl_evenable_disk_eject()
   takes the domid of the stub domain when the guest has one (libxl_disk.c:95-98). The mail says "From the code,
   with a device-model stub domain, libxl watches the frontend directory of the stub domain instead." and "I
   reproduced the crash with xl and libxl built from staging fd1959f8f6f5, with the device model in dom0."
2. "(permissions n1,r0)": accepted. The parenthetical is gone from the mail. The proof README now gives "n1,r0 for
   domain 1 and n2,r0 for domain 2".

Non-blocking:
- Recipient, subject, dates, question: kept.
- Limit of the observed effect: accepted ("In my tests, only the xl monitor of that guest crashed, and I saw no
  effect on another domain.").
- Qubes OS component: accepted ("neither does qubesd, the Qubes OS daemon").
- "made this event read" and the follow-up subject: accepted ("made libxl read the backend pointer for this event
  ..."; "Its follow-up, commit 62b4d4769ca3, fixed the XenStore node name that this change used.").
- API sentence: accepted ("The libxl API check on 13 December reported backend domid 99 after the guest-owned
  backend node was rewritten.").
- Untested path: accepted ("I haven't tested the following path." opens the paragraph). The operations are
  predictions ("would"), and the paragraph ends "I haven't established what a guest can do with these writes."
- Staging and stable comparisons together: accepted (one paragraph after the code list).
- Excerpt attribution: accepted ("The dom0 kernel logged this on 15 December:").
- "A fix has to make libxl read": kept. It states a requirement, like the other four reports.
- Link sentence: accepted.
- Models used: kept on one line.
