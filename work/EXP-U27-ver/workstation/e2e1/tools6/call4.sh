#!/bin/bash
# usage: call4.sh FUNCTION RUN [ARGS...]   (lib.sh plus the functions of lib4.sh)
. /root/completion-20261212/EXP-U27-ver/tools/lib.sh
. /root/completion-20261212/EXP-U27-ver/tools/lib4.sh
f=$1; shift; RUN=$1
mkdir -p $R/$RUN
"$f" "$@"
