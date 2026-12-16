#!/bin/bash
# gui-fuzz: common setup inside a fuzz container: private X server with the shipped shmoverride
export DISPLAY=:1
mkdir -p /run/qubes /etc/qubes /out/logs /out/crashes
start_x() {
  rm -f /run/qubes/shm.id.1 /tmp/.X1-lock /tmp/.X11-unix/X1 /run/qubes/qubes-clipboard.bin*
  LD_PRELOAD="/work/build/stubxen.so /opt/shipped/usr/lib64/qubes-gui-daemon/shmoverride.so" \
    Xvfb :1 -screen 0 1920x1080x24 -nolisten tcp -noreset >> /out/logs/xvfb-$ID.log 2>&1 &
  XPID=$!
  for i in $(seq 1 200); do [ -S /tmp/.X11-unix/X1 ] && [ -s /run/qubes/shm.id.1 ] && break; sleep 0.05; done
  grep -q "running with shm file" /out/logs/xvfb-$ID.log || { echo "shmoverride not active"; exit 3; }
}
stop_x() { kill $XPID 2>/dev/null; wait $XPID 2>/dev/null; }
export ASAN_OPTIONS=detect_leaks=0:allocator_may_return_null=1:max_malloc_fill_size=1048576:detect_stack_use_after_return=1:strict_string_checks=1:symbolize=1
export UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1
export U22_ICON=/work/build/icon.png
# variants: how dom0 starts the daemon for this qube (guid.conf written by qvm-start-daemon, command line)
set_variant() {
  cp /opt/shipped/etc/qubes/guid.conf /etc/qubes/guid.conf
  unset U22_GUID_ARGS U22_CHILD_EXIT U22_GUIVM U22_POLICY
  case "$1" in
    default) ;;
    verbose) export U22_GUID_ARGS="-v -v" ;;
    utf8fs)  printf 'global: {\n allow_utf8_titles = true;\n allow_fullscreen = true;\n}\n' > /etc/qubes/guid.conf; export U22_GUID_ARGS="-q" ;;
    traybg)  printf 'global: {\n trayicon_mode = "bg";\n}\n' > /etc/qubes/guid.conf; export U22_GUID_ARGS="-q" ;;
    trayborder) printf 'global: {\n trayicon_mode = "border2";\n}\n' > /etc/qubes/guid.conf; export U22_GUID_ARGS="-q" ;;
    traytint2) printf 'global: {\n trayicon_mode = "tint+whitehack";\n}\n' > /etc/qubes/guid.conf; export U22_GUID_ARGS="-q -T" ;;
    ebuf)    printf 'global: {\n events_max_delay = 40;\n}\n' > /etc/qubes/guid.conf; export U22_GUID_ARGS="-q" ;;
    hvm)     export U22_GUID_ARGS="-q -t 8 -Q"; export U22_CHILD_EXIT=0 ;;
    guivm)   export U22_GUIVM=1; export U22_GUID_ARGS="-q" ;;
    deny)    export U22_POLICY=deny; export U22_GUID_ARGS="-q" ;;
    noovr)   printf 'global: {\n override_redirect_protection = false;\n override_redirect = "disabled";\n}\n' > /etc/qubes/guid.conf; export U22_GUID_ARGS="-q" ;;
    *) echo "unknown variant $1"; exit 2 ;;
  esac
}
