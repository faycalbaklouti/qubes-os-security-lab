#!/bin/bash
# EXP-U2-01 sub-claim: is devices_denied "bypassed" by upper-case or over-long interface values?
. /root/e2e/exp-u2-ver/e2e/lib.sh
hdr
quiet qvm-start --skip-if-running $B $F
r qvm-prefs $F devices_denied 'ue0****'
r qvm-prefs $F devices_denied
for v in ':e00101:' ':E00101:' ':0e00101:' ':ff0000:' ':030101:'; do
  usbwr $B "$v"
  r qvm-usb list $B
  r qvm-usb attach $F $B:1-1
done
r qvm-prefs -D $F devices_denied
usbclear $B
quiet qvm-shutdown --wait $F
