Title: Split lock detection is enabled, causing Windows VMs to crash

## Please identify some basic details to help process the report

### A. Provide Hardware Details

1. What board are you using? (Choose from the list of boards [here](https://github.com/linuxboot/heads/tree/master/boards))

heads/qubes on an 11th gen Intel (tigerlake). See linked issue below for more reports.


## Please describe the problem

**Describe the bug**

Heads (Linux) enables "Split lock detect" feature, which is supposed to be enabled only if you are in control of the whole software/firmware stack. Linux can deal with it (in fact, that's default in Linux), but Windows (VM) crashes. This decision should be left to the OS, not enforced by the firmware.

**To Reproduce**
Steps to reproduce the behavior:
1. Install qubes on heads, on affected hardware
2. Install Windows vm
3. Run it for a bit?
4. See BSOD

**Expected behavior**

No crash

**Additional context**

https://github.com/QubesOS/qubes-issues/issues/11300

