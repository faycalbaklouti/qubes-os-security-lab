#!/bin/bash
# usage: commit.sh <workdir> <msgfile> <patchdir>
set -e
cd "$1"
git add -A
GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com \
  git -c commit.gpgsign=false commit -q --author="faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>" -F "$2"
mkdir -p "$3"; rm -f "$3"/*.patch
git format-patch -q -1 -o "$3"
ls "$3"; git log -1 --format="%H %an <%ae>"
