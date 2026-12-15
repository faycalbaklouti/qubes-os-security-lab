#!/bin/bash
# usage: call3.sh FUNCTION RUN [ARGS...]   (lib.sh plus the extra-run functions of lib3.sh)
. /root/completion-20261212/EXP-U27-ver/tools/lib.sh
. /root/completion-20261212/EXP-U27-ver/tools/lib3.sh
f=$1; shift; RUN=$1
mkdir -p $R/$RUN
"$f" "$@"
