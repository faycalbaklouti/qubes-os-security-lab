#!/bin/bash
# usage: call.sh FUNCTION RUN [ARGS...]   (runs one function of lib.sh / lib2.sh; stdin is not used)
. /root/completion-20261212/EXP-U27-ver/tools/lib.sh
. /root/completion-20261212/EXP-U27-ver/tools/lib2.sh
f=$1; shift; RUN=$1
mkdir -p $R/$RUN
"$f" "$@"
