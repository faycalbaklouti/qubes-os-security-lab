# XEN-KITS-libxl-eject, answers to round 4

Author of the answers and the revised mail: Claude Opus 5.5, 2026-12-15. Valid critiques: GPT 6.3 Astra (no blocking
points) and Gemini 4 Neon (2 blocking points). Gemini 4 Carbon timed out (900 s) and counts as not done. Round 4 was
the fourth round, so round 5 is the arbiter round the council skill prescribes, with a question on the points the
text keeps. New facts are in `evidence-libxl-eject.md`, section "Added for round 5".

## Gemini 4 Neon

Blocking:
1. Where and when libxl reads the backend pointer: accepted. libxl_evenable_disk_eject() only records
   "<frontend>/backend" as the backend pointer and reads "dev" at setup; disk_eject_xswatch_callback() reads the
   backend pointer each time the watch fires (libxl_disk.c:107-116 and 44 at 63ff34b475b8). Paragraph 4 now says: "When
   xl enables the event, libxl_evenable_disk_eject() reads "dev" from the frontend directory. It also records the
   backend node of that directory as the backend pointer, which disk_eject_xswatch_callback() reads each time the
   eject watch fires."
2. The libvirt and qubesd claim goes beyond the evidence: accepted. The qubesd clause is gone: qubesd manages Xen
   through libvirt and doesn't call libxl itself, and no qubesd check was recorded. The libvirt claim now rests on a
   check of libvirt master f7f2bbab75b9 (14 Dec): its src/libxl code enables only the domain death event, and nothing
   there handles disk eject. The evidence file records the commands and hits, and the linked proof README says the
   same in its libxl section. Mail: "The libxl driver of libvirt doesn't enable this event: at libvirt master
   f7f2bbab75b9 it enables only the domain death event."

Non-blocking:
- Stub-domain scope: accepted. "From the code, with a device-model stub domain, libxl watches and reads the frontend
  directory of the stub domain instead, so the stub domain owns those nodes, not the guest." The code list now starts
  at libxl_disk.c:95-116, which includes the stub-domain lookup (95-98).
- S2 on "Writing "eject" to its own frontend node ... is enough": accepted ("It only has to write "eject" to its own
  frontend node device/vbd/<devid>/eject, and the monitor dies with SIGSEGV.").
- W11 in the NULL/strcmp() sentence: accepted, split into two sentences. The sentence "At staging 63ff34b475b8,
  libxl_disk.c and xl_vmcontrol.c are the same as in the tested tree." is kept: the two file names are what the reader
  checks.
- T2/T3 and S3 on "The libxl API check": accepted ("In a test of the libxl event API on 13 December, the event carried
  backend domid 99 after the test rewrote that node."). The 13 Dec log shows a test program in dom0 doing the rewrite.
- W3 "made the write itself": accepted ("wrote the eject node itself").
- S7 in the link paragraph: accepted ("the four 13 December logs (guest-written nodes, fixed build, reverted build,
  event check)").
- Helper name, comma spacing, README permissions: accepted. The fix sentence names libxl__domain_device_libxl_path(),
  which builds the /libxl path and is already used at libxl_disk.c:802 and 1645; the list reads "1371, 1580"; the
  README now gives n1,r0 for domain 1 and n2,r0 for domain 2, as the 15 Dec log shows.

## GPT 6.3 Astra (no blocking points)

- Distinguish setting up the watch from reading the pointer: accepted, with Neon's blocking point 1.
- "The frontend has no "dev" node" as an observation of these tests: kept. libxl writes "dev" only under the /libxl
  path (both logs list it there, owned by dom0, and not in the frontend), so the sentence states the normal state;
  the untested paragraph covers a guest that adds one.
- Split the two predicted effects: accepted ("It would also store the disk with that domid in the saved domain
  configuration." is its own sentence).
- Explanation of the failure before the XSA history: kept, and put to the arbiter round. The XSA history tells the
  security team why this report goes to them, and the paragraph ends with the classification question.
- Source references below the observed result: kept, and put to the arbiter round. The list follows the untested
  path whose lines it cites.
- "Every run without the fix killed the monitor": kept. It covers the three unmodified runs and the reverted build,
  and all of them killed the monitor.
- README "(n1,r0)": accepted, fixed in the README.
- Retained items (subject, impact first, tested configuration, stub-domain qualification, limits, the question, the
  fix in words, one link, the disclosure): kept.
- CHOICE, option B: agreed; it is the route in PLAN.md.
