#!/bin/bash
W=/srv/qubes-lab/runs/completion-20261212/EXP-U22
G=$W/src/qubes-gui-daemon
cd $G
echo "== origin/main: $(git rev-parse origin/main)  describe: $(git describe --tags origin/main 2>/dev/null)"
echo "== commits that added the position asserts"
git log --format='%h %ad %an %s' --date=short -S'vm_window->x should have been rejected earlier' origin/main -- gui-daemon/xside.c | head
git log --format='%h %ad %an %s' --date=short -S'vm_window->x >= -MAX_WINDOW_WIDTH' origin/main -- gui-daemon/xside.c | head
echo "== tags containing the first such commit"
c=$(git log --format='%h' -S'vm_window->x should have been rejected earlier' origin/main -- gui-daemon/xside.c | tail -1)
[ -n "$c" ] && git tag --contains $c | head -12 && git show --stat --format='%H%n%an <%ae>%n%ad%n%s%n%n%b' $c | head -40
echo "== NDEBUG / assert handling in the build"
grep -rn "NDEBUG" --include=Makefile --include=*.spec* --include=*.in --include=*.mk . 2>/dev/null | head
grep -n "CFLAGS" gui-daemon/Makefile | head -20
echo "== size hints in handle_create / elsewhere"
grep -n "USPosition\|PPosition\|XSetWMNormalHints\|my_size_hints.flags\|win_gravity" gui-daemon/xside.c | head -20
echo "== UnmapNotify handling"
grep -n "UnmapNotify\|process_xevent_unmap\|XWithdrawWindow\|XIconifyWindow" gui-daemon/xside.c | head -20
echo "== protocol limits"
grep -rn "define MAX_WINDOW_WIDTH\|define MAX_WINDOW_HEIGHT" $W/src/qubes-gui-common/include/ /usr/include/qubes-gui-protocol.h 2>/dev/null
echo "== root size use / checks"
grep -n "root_width\|root_height" gui-daemon/xside.c | head -30
