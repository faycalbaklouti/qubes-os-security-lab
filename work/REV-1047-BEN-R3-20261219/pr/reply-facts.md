# Facts for one top-level comment on QubesOS/qubes-core-admin#1047, answering ben-grande's three comments of 19 Dec

His comments (04:53, 05:00, 05:05 UTC):
1. "1fd52e68 looks sane." and the four PCI commits "should be squashed and the commit message adapted to all those
   changes." Then he quoted our results table: "some of the timings are slow just on first run right? Can you make a
   table that includes column of 'creating cache' and 'with cache'?"
2. "please try with different number of running qubes, such as 10 and 20 and 30. It doesn't need to be full OSes"
   and "This PR seems to be the last one to fix ... #10569, please include it in the commit message".
3. "Should also close this issue via commit message: #9902".

What was done, one short sentence each, answer first:
- The four commits are one now, "ext/pci: cache PCI devices and their attachments", with `Co-authored-by: Ben Grande`.
  The other commits are unchanged and the final tree is the same as before.
- The description has a new table with "creating cache" and "with cache" for 8, 10, 20 and 30 running qubes. The
  extra qubes are standalone HVM qubes without an OS.
- Answer to "slow just on first run?": only the PCI listing has a cache; its first listing after a restart takes
  60-130 ms longer than later ones. The main effect is the running qubes: on main `qvm-block ls` grows from 2.0 s
  with 8 running qubes to 7.6 s with 30, on this branch from 0.37 s to 0.89 s.
- `Fixes QubesOS/qubes-issues#10569` and `Fixes QubesOS/qubes-issues#9902` are in "ext/block: look attachments up once
  per device listing", since both issues come from listing the USB storage devices of sys-usb.
- One caveat for #9902, said plainly: at 30 running qubes `qvm-block attach` of a sys-usb device takes 0.7 s instead
  of 2.6 s, but the longest concurrent `qvm-ls` call during attach and detach was about 3.2 s on both builds, so some
  of the freeze may remain. `qvm-usb attach` wasn't tested (the USB proxy listed no devices in the test lab).
  End with a direct question whether he still wants #9902 closed by this PR.

Style: a few short sentences, no list with bold labels, no recap of the body's tables, no thanks or helpdesk
phrases. Last line, exactly in this form: `Written with AI assistance (<steps and models>).` with: squash, commit
messages and measurements by Claude Opus 5.5, reply drafted by WRITER_MODEL, reviewed by GPT 6.3 Astra. I fill in
WRITER_MODEL from the log.
