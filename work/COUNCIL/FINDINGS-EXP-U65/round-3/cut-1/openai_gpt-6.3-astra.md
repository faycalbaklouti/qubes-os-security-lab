DELETE "Other versions were not tested." because the advisory's “What was not tested” section already says this.
DELETE "The prompt stayed in view in 2 of 2 runs." because the verified fix row already gives this result and links to the workaround.
DELETE "No fix exists." because the verified fix row already says “None.”
DELETE "KDE Plasma isn't the default desktop of Qubes OS." because the audit's “Not covered” section identifies Xfce as the default desktop.
DELETE ", installed as the Qubes KDE guide describes" because the audit introduction already explains how KDE was installed.
REPLACE "The second run repeated the focus and stacking questions on another test system" WITH "The second run rechecked focus and stacking on another test system" because the shorter wording describes the same checks.
REPLACE "The grouped task manager entry still lists each window with its `[qube]` prefix and the mark of its qube." WITH "The grouped entry still lists each window with its `[qube]` prefix and qube mark." because the preceding table identifies the task manager.
REPLACE "In each of the 16 approved runs, the 10 hidden approvals and the 6 with the prompt in view," WITH "In all 16 approved runs (10 hidden, 6 visible)," because the parenthesis preserves the breakdown without repeating “approvals.”
REPLACE "the dom0 journal lines of the run say" WITH "the dom0 journal says" because the sentence already identifies the runs.
REPLACE "the virtual keyboard of the virtual machine" WITH "the VM's virtual keyboard" because the setup already identifies the virtual machine.
REPLACE "The refused paste in the clipboard check showed no notice." WITH "The refused paste showed no notice." because the preceding clipboard section identifies the check.
REPLACE "One host-side script of the second run, which only set up access to its lab, is left out." WITH "The second run omits one host script used only for lab access." because the shorter sentence preserves the omission and the script's purpose.
