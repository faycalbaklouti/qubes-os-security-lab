# Council RESUBMIT-V3-gui-daemon-3-PR-199-body, round 1 (prose, QubesOS/qubes-gui-daemon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 35 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 24 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-daemon-3-PR-199-body/round-1/cut-body-r1.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A default install isn't affected, because privcmd is open to the `qubes` group today." WITH "Default installs are unaffected: the `qubes` group can open privcmd."
- REPLACE "An interface qube would hit this once privcmd is made root-only, as QubesOS/qubes-issues#9717 proposes, so this change is needed before that restriction can ship." WITH "Interface qubes need this fix before privcmd can become root-only as proposed in QubesOS/qubes-issues#9717."
- REPLACE "Window contents shared with grant references go through `/dev/xen/gntdev`." WITH "Grant references use `/dev/xen/gntdev`."
- REPLACE "With this change, a failed `xc_interface_open()` is logged as `shmoverride xc_interface_open (MFN mappings disabled)` and the override stays active." WITH "The override now stays active when `xc_interface_open()` fails and logs `shmoverride xc_interface_open (MFN mappings disabled)`."
- REPLACE "When there is no handle, `mmap_mfns()` fails with EINVAL. An MFN request then gets `MAP_FAILED` instead of passing a NULL handle to `xc_map_foreign_pages()`." WITH "Without a handle, `mmap_mfns()` returns `MAP_FAILED` with EINVAL instead of passing NULL to `xc_map_foreign_pages()`."
- REPLACE "I ran this on Qubes OS 4.3.2 on real hardware, with dom0 standing in for the interface qube: an Xephyr X server with `shmoverride.so` preloaded ran as the desktop user in a mount namespace where privcmd gives EACCES, and `qubes-guid` for a test qube ran on it." WITH "On real hardware running Qubes OS 4.3.2, dom0 stood in for the interface qube. I ran Xephyr as the desktop user with `shmoverride.so` preloaded in a mount namespace where privcmd returned EACCES. The test qube's `qubes-guid` used that display."
- REPLACE "I installed `main`, this change and `main` again in turn: with `main` the Xephyr window stayed empty and `qubes-guid` exited, with this change the qube's xterm was shown, and with `main` again it was empty again." WITH "On `main`, Xephyr stayed empty and `qubes-guid` exited. Installing this change showed the qube's xterm. Reinstalling `main` left Xephyr empty again."
- REPLACE "The RPMs were built from the repository's spec at an earlier commit of this branch that differs only in one comment line, and its `shmoverride.so` has the same `.text`, `.rodata` and `.data` sections as a build of this commit." WITH "The tested RPMs used the repository's spec at an earlier commit differing only by one comment line. Its `shmoverride.so` matches this build's `.text`, `.rodata` and `.data` sections."
- REPLACE "Build and unit tests, on <code>main</code> and on this change (<code>host-fc41</code> CI image)" WITH "Build and unit tests on <code>main</code> and this change (<code>host-fc41</code> CI image)"

### Reader

1. This lets interface qubes display windows even when their X server can't open `/dev/xen/privcmd`. It removes a prerequisite for restricting that device to root without breaking the GUI.

2. An X server without privcmd access disables the shared memory override, so `qubes-guid` exits and no qube windows appear. Default installations are unaffected. Interface qubes would hit this problem under the proposed permissions change.

3. The override stays active if opening privcmd fails. Grant mappings continue to work, while MFN mapping requests fail with `MAP_FAILED` and `EINVAL`.

4. Only MFN mappings require privcmd, and `qubes-guid` accepts them only in dom0. Interface qubes use grant references through a separate device, so disabling the entire override is unnecessary.

5. I'd check that grant-backed windows display correctly without privcmd, that all paths handle a missing Xen control handle safely, and that MFN mappings still work in dom0 when privcmd is accessible.

6. I would have skimmed these sentences:
   - "`qubes-guid` then exits with `Missing /var/run/qubes/shm.id.18; run X with preloaded shmoverride`."
   - "Written with AI assistance: AI models found the problem, wrote the patch and this text, and ran the builds and the test on Qubes OS on real hardware, and nothing was checked by hand."

7. Yes. I'd want to see whether the test confirmed that actual qube windows appeared with privcmd denied, rather than merely confirming that the override loaded successfully.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-daemon-3-PR-199-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is about how `shmoverride` maps grant references when `privcmd` is unavailable. The change aims to keep those mappings working.

2. The title suggests grant mapping fails without `privcmd`. Who encounters this and what they see are not stated.

3. It keeps grant mapping working without `privcmd`. How it does so is not stated.

4. Not stated.

5. When is `privcmd` unavailable in a supported configuration? Which mapping path still works in that case? Does the change preserve existing behavior when `privcmd` is available?

6. None. Only the title was visible.

7. Yes. I'd want to see grant mapping succeed without `privcmd` and a regression check with it available. No “Testing and verification” section was visible.
