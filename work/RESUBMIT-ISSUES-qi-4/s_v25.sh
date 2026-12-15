#!/bin/bash
R=/srv/qubes-lab/repos; T=/srv/qubes-lab/tracker
echo "== usb-shipped.txt"; git -C $T show 7dca3f82:proofs/QubesOS__qubes-app-linux-usb-proxy__65/usb-shipped.txt | head -30
cd $R/qubes-video-companion && git fetch -q origin 2>/dev/null
echo "== qvc sender: calls to other services"; git grep -n -E 'qrexec-client-vm|WebcamAttach|WebcamDetach|qvc\.' 59c77ad47812a9d540879420c1687540ee093257 -- sender/ qubes-rpc/ 2>/dev/null | grep -v -E '^\S+:qubes-rpc/policies' | head -20
echo "== webcam.py 25-50"; git show 59c77ad47812a9d540879420c1687540ee093257:sender/webcam.py | sed -n 25,50p
