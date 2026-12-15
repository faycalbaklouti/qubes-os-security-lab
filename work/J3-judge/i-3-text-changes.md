# i-3: text changes for `issue.md` and `pr.md`

These are edits to the kit's texts. Fill the `<...>` fields from the nested first-boot run. The final wording still goes through the prose step.

## issue.md

Title: keep `Initial setup ignores the "Automatically accept USB keyboard" checkbox`. No `[low priority]` tag.

1. `### Qubes OS release`: replace the line with
   `Qubes OS 4.3.2 (qubes-anaconda-addon 4.3.4, which is also current main)`

2. `### Brief summary`: replace the last sentence
   `A YubiKey or a wireless receiver plugged in during setup counts as a USB keyboard.`
   with
   `Devices that only look like a keyboard, such as a YubiKey, count too (#7674).`
   Nobody tested a wireless receiver, so it goes.

3. `### Steps to reproduce`: step 1 must describe the run that was done. If the run used QEMU's `usb-kbd`, write
   `1. Install Qubes OS 4.3.2 on a machine with a USB keyboard attached (I used a VM with a PS/2 keyboard plus an emulated USB keyboard).`
   Keep steps 2 and 3.

4. `### Expected behavior` and `### Actual behavior`: keep only the policy line in each.
   Expected: `qubes.InputKeyboard * sys-usb dom0 deny`
   Actual: `qubes.InputKeyboard * sys-usb dom0 allow`, the same as with the box left ticked.
   Move the kernel command line to one sentence in Additional information, and only if the first boot showed it:
   `The kernel command line also gets usbcore.authorized_default=0 instead of rd.qubes.hide_all_usb.`

5. `### Additional information`, first paragraph: keep, and add one sentence after "always wins":
   `The line has been missing since the option was added in qubes-anaconda-addon#15.`
   (Checked in the #15 diff: `refresh()` sets the box, `apply()` has no keyboard line.)

6. Workaround paragraph: keep it only if the first-boot lane changed the line to `deny` on the stock install and saw the effect. Drop `(or ask default_target=dom0)`. Add:
   `Installs made before the fix keep allow until this is changed by hand.`
   If the workaround was not run, replace the paragraph with that one sentence plus "To check an existing install, look at the same file."

7. Last paragraph: delete everything from `I checked this in dom0 on Qubes OS 4.3. I loaded the installed spoke under real GTK with a stub service` to `I did not run a full first boot.` Replace with:
   `Seen on a fresh install of Qubes-R4.3.2-x86_64.iso in a VM: <one line with the policy file content after unticking the box>. Log and screenshots: <PERMALINK>. Fix: QubesOS/qubes-anaconda-addon#<PR>.`

8. Size: the kit's text is 2,283 bytes. After these edits it must be under 2,200.

## pr.md

Title: keep `Save the USB keyboard choice in initial setup`.

1. Keep paragraphs 1 and 2 as they are.

2. Replace paragraph 3 (`A greyed-out box (sys-usb unticked) is now saved as unticked ...`) with the consequence in plain words:
   `With sys-usb unticked the keyboard box is greyed out and is now saved as off, like the mouse box. One sequence changes for a detected keyboard: untick sys-usb, leave the screen, come back and tick sys-usb again. The keyboard box is then unticked (the INFO text is shown) and has to be ticked again. Before, a detected keyboard was always allowed. #27 touches the same boxes; the two merge cleanly.`

3. Replace the whole `Testing, in dom0 ...` paragraph, its table and the `A pytest with stub widgets ...` paragraph with the first-boot result:

   ```
   Tested on a fresh install of Qubes-R4.3.2-x86_64.iso in a VM with a PS/2 keyboard and an emulated USB keyboard. The fix was installed as <RPM name-version, or "the one changed file, sha256 before/after in the log"> before initial setup.

   | Initial setup | 4.3.4 | with this PR |
   |---|---|---|
   | keyboard box unticked | `qubes.InputKeyboard * sys-usb dom0 allow` | `... deny` |
   | keyboard box left ticked | `... allow` | `... allow` |

   Screenshot of the screen and the logs: <PERMALINK>
   ```

   Add one sentence for anything the VM could not show (for example `sys-usb did not start in the VM (no IOMMU), so I only checked the files that initial setup wrote.`).

4. Delete `I did not run a full first boot.`

5. Keep `Fixes QubesOS/qubes-issues#<ISSUE>` and the disclosure line. Stay under 2,200 bytes.

## commit-msg.txt

Add a blank line and `Fixes QubesOS/qubes-issues#<ISSUE>` at the end of the body. The rest is fine (subject 46 characters).
