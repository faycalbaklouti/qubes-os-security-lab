#!/bin/bash
# run-pr21.sh <tag> <step>...: qubes.OpenInVM cases from e2e-rcaw-mgmt to e2e-rcaw-win; each step opens one file and records
# what runs in the Windows qube, a full-screen capture, what the caller gets back and when the call returns.
T=$1; shift
D=/root/e2e/RESUBMIT-CODE-core-agent-windows; R=$D/runs/pr21-$T; mkdir -p $R
exec > >(tee -a $R/run.log) 2>&1
W() { bash $D/wrun.sh "$@" | grep -v -E '^(Microsoft Windows|\(c\) Microsoft|C:\\Windows\\System32>|<Objs|$)'; }
echo "=== pr21 $T $(date -u +%FT%TZ) dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) steps: $*"
bash $D/guistart.sh >/dev/null
W SYSTEM $D/ps/hash.ps1 | grep vm-file-editor

wait_window() {  # wait_window <title part> <seconds>: until a visible window has that title part
  for i in $(seq 1 $(( $2 / 3 ))); do
    r=$(bash $D/wrun.sh user $D/ps/winrect.ps1 "$1" | grep '^RECT')
    case "$r" in "RECT none"|"") ;; *) echo "window: ${r#RECT * * * * }"; return 0;; esac
  done
  echo "no window with '$1' after $2 s"; return 1
}

open_file() {  # open_file <file> <window title to wait for> <edit-txt|edit-docx|close|end> [note]
  f=$1; win=$2; act=$3; n=$(echo "$f" | tr ':/' '__')
  echo "--- e2e-rcaw-mgmt: qvm-open-in-vm e2e-rcaw-win '$f' ${4:-}"
  qvm-run -q --pass-io e2e-rcaw-mgmt "rm -rf w21 && mkdir w21 && cp 't21/$f' 'w21/$f' && echo \"sent: \$(sha256sum 'w21/$f' | cut -c1-16)\" && timeout 900 qvm-open-in-vm e2e-rcaw-win 'w21/$f'; echo \"qvm-open-in-vm exit code: \$? at \$(date -u +%T)\"; echo \"back: \$(sha256sum 'w21/$f' | cut -c1-16)\"; case '$f' in *.txt) echo 'text now:'; cat 'w21/$f';; *.docx) echo 'document text now:'; unzip -p 'w21/$f' word/document.xml | grep -o '<w:t[^>]*>[^<]*</w:t>' | sed 's/<[^>]*>//g';; esac" > $R/open-$n.log 2>&1 &
  opid=$!
  wait_window "$win" 45
  W SYSTEM $D/ps/procs.ps1 | grep -E 'pid=|marker' | cut -c1-220
  W SYSTEM $D/ps/tempfiles.ps1
  flock -w 900 /root/e2e/LOCK.display bash $D/shot.sh $R/screen-$n.png "Windows Desktop" | tail -1
  case $act in
    edit-txt) flock -w 900 /root/e2e/LOCK.display bash $D/edit.sh $R "$win" ' edited in Windows' txt ;;
    edit-docx) flock -w 900 /root/e2e/LOCK.display bash $D/edit.sh $R "$win" ' edited in LibreOffice' docx ;;
    close) flock -w 900 /root/e2e/LOCK.display bash $D/edit.sh $R "$win" '' close ;;
    end) W SYSTEM $D/ps/procs.ps1 kill | grep killed ;;
  esac
  for i in $(seq 1 90); do kill -0 $opid 2>/dev/null || break; sleep 1; done
  if kill -0 $opid 2>/dev/null; then
    echo "qvm-open-in-vm still waiting 90 s after '$act' at $(date -u +%T); test processes left:"
    W SYSTEM $D/ps/procs.ps1 | grep -E 'pid=' | cut -c1-160
    W SYSTEM $D/ps/procs.ps1 kill | grep killed
    wait $opid
  fi
  cat $R/open-$n.log
  W SYSTEM $D/ps/vfelog.ps1 | tail -4
  W SYSTEM $D/ps/procs.ps1 | grep -E 'marker'
  W SYSTEM $D/ps/procs.ps1 kill | grep -c killed >/dev/null
}

for step in "$@"; do
  echo "##### step $step $(date -u +%FT%TZ)"
  case $step in
    files)
      qvm-run -q --pass-io e2e-rcaw-mgmt 'rm -rf t21 && mkdir t21'
      for f in $D/files/t21/*; do qvm-run -q --pass-io e2e-rcaw-mgmt "cat > 't21/$(basename "$f")'" < "$f"; done
      W SYSTEM $D/ps/calcb64.ps1 | tr -d '\r\n' | base64 -d > $R/tool.exe
      qvm-run -q --pass-io e2e-rcaw-mgmt "cat > t21/tool.exe" < $R/tool.exe
      qvm-run -q --pass-io e2e-rcaw-mgmt 'cd t21 && cp payload.bat "x.bat." && cp payload.bat "a.pdf:b.bat" && cp notes.txt notes2.txt && cp notes.txt notes3.txt && cp picture.png picture.rcawedit && cp notes.txt new.rcawnew && ls -l && sha256sum * | cut -c1-16,65-'
      ;;
    dump) W SYSTEM $D/ps/handlers.ps1 dump ;;
    race)
      W SYSTEM $D/ps/handlers.ps1 reset
      echo "--- e2e-rcaw-mgmt: two qvm-open-in-vm calls started together, no list yet"
      pids=()
      for f in notes2.txt notes3.txt; do
        qvm-run -q --pass-io e2e-rcaw-mgmt "rm -rf r21-$f && mkdir r21-$f && cp 't21/$f' 'r21-$f/$f' && timeout 600 qvm-open-in-vm e2e-rcaw-win 'r21-$f/$f'; echo \"$f: qvm-open-in-vm exit code: \$? at \$(date -u +%T)\"" > $R/race-$f.log 2>&1 &
        pids+=($!)
      done
      wait_window notes2.txt 60; wait_window notes3.txt 60
      W SYSTEM $D/ps/procs.ps1 | grep -E 'pid=' | cut -c1-160
      W SYSTEM $D/ps/handlers.ps1 dump | grep -E '^key|^entries|^list sha256'
      W SYSTEM $D/ps/procs.ps1 kill | grep killed
      wait "${pids[@]}"; cat $R/race-*.log
      W SYSTEM $D/ps/vfelog.ps1 | tail -6
      ;;
    single)
      W SYSTEM $D/ps/handlers.ps1 reset
      open_file notes2.txt notes2.txt end "(one call, no list yet: the list built by a single run)"
      W SYSTEM $D/ps/handlers.ps1 dump | grep -E '^key|^entries|^list sha256'
      ;;
    uac-on|uac-off)
      v=1; [ $step = uac-off ] && v=0
      W SYSTEM $D/ps/uac.ps1 $v
      qvm-shutdown --wait --timeout 180 e2e-rcaw-win || { echo "shutdown timed out, killing"; qvm-kill e2e-rcaw-win; }
      sleep 5; qvm-start e2e-rcaw-win
      bash $D/guistart.sh >/dev/null
      for i in $(seq 1 60); do timeout 20 qvm-run -u SYSTEM -p e2e-rcaw-win "cmd /c echo qrexec-ok" < /dev/null 2>/dev/null | grep -q qrexec-ok && break; sleep 10; done
      sleep 20; . $D/session.sh; echo "dom0 window: $(X 'timeout 5 wmctrl -l' | grep -c 'e2e-rcaw-win')"
      W SYSTEM $D/ps/uac.ps1 show
      W user $D/ps/whoami.ps1
      ;;
    reset) W SYSTEM $D/ps/handlers.ps1 reset ;;
    bat) open_file payload.bat "${BATWIN:-payload.bat}" end "(batch file: whoami to a marker, then start calc.exe)" ;;
    exe) open_file tool.exe "${EXEWIN:-tool.exe}" end "(a copy of C:\\Windows\\System32\\calc.exe)" ;;
    vbs) open_file test.rcawvbs "${VBSWIN:-test.rcawvbs}" end "(test type mapped to wscript.exe before the first run)" ;;
    pdf) open_file report.pdf "report.pdf" close "(Edge not running)" ;;
    pdfwarm)
      W user $D/ps/startedge.ps1
      wait_window "Microsoft" 30
      open_file report.pdf "report.pdf" close "(Edge already running)" ;;
    docx) open_file letter.docx "letter.docx" edit-docx "(edited in LibreOffice, saved, closed)" ;;
    txt) open_file notes.txt "notes.txt" edit-txt "(edited, saved, closed)" ;;
    txtsame) open_file notes.txt "notes.txt" close "(closed without saving)" ;;
    names) open_file "x.bat." "x.bat" end "(name with a trailing dot)"; open_file "a.pdf:b.bat" "b.bat" end "(name with an NTFS stream)" ;;
    newtype) W user $D/ps/regtypes.ps1 after; open_file new.rcawnew "new.rcawnew" end "(type registered after the list was built)" ;;
    handedit) W SYSTEM $D/ps/handlers.ps1 edit; open_file picture.rcawedit "${EDITWIN:-Paint}" end "(entry added to the list by hand)" ;;
    editor) W SYSTEM $D/ps/handlers.ps1 editor; open_file notes2.txt "notes2.txt" end "(FileEditor set to C:\\Windows\\notepad.exe)"; W SYSTEM $D/ps/handlers.ps1 noeditor ;;
    *) echo "unknown step $step" ;;
  esac
done
echo "=== done $(date -u +%FT%TZ)"
