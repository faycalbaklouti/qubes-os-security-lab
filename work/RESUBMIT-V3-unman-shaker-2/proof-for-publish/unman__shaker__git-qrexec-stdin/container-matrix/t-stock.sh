#!/bin/sh
# git-qrexec main (963a992) with qrexec-client-vm replaced by wc -c
GIT_EXT_SERVICE=git-upload-pack
( echo $GIT_EXT_SERVICE $2 $3; exec cat)| tee -a  /tmp/log > /tmp/log2 &
(echo $GIT_EXT_SERVICE $2 $3; exec cat) | wc -c
