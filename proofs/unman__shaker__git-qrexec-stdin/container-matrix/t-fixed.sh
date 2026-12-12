#!/bin/sh
# git-qrexec with the fix, qrexec-client-vm replaced by wc -c
GIT_EXT_SERVICE=git-upload-pack
( echo $GIT_EXT_SERVICE $2 $3; exec cat) </dev/null | tee -a  /tmp/log > /tmp/log2 &
(echo $GIT_EXT_SERVICE $2 $3; exec cat) | wc -c
