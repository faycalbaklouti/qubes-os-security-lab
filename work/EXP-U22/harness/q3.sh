#!/bin/bash
S=/srv/qubes-lab/runs/completion-20261212/EXP-U22/build/src-main
cd $S
echo "== MAX_WINDOW defs"; grep -rn "MAX_WINDOW_WIDTH\|MAX_WINDOW_HEIGHT" --include=*.h --include=*.c . | head -40
echo "== function starts"
grep -n "^static void process_xevent_configure\|^static void moveresize_vm_window\|^static void do_shm_update\|^static void handle_configure_from_vm\|^static int force_on_screen\|^static void process_xevent_expose\|^static void handle_shmimage\|^static void handle_map\|^static void process_xevent_reparent\|^static void handle_create\|^static void fix_docked_xy\|^static void handle_dock\|^static void process_xevent_mapnotify" gui-daemon/xside.c
