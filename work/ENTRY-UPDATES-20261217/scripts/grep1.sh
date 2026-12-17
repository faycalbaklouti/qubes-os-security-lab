
cd /srv/qubes-lab/runs/completion-20261212
pats=(
 'unpack\.c'
 'do_unpack'
 'qfile-dom0-unpacker'
 'qvm_template_gui|qvm-template-gui|template_manager'
 'qubes-dom0-updates\.cron|check-only'
 'qubes-check-reboot-required'
 'qubes-export-repo-keys'
 'qubes-dist-upgrade|dist_upgrade|dist-upgrade'
 'qubes-fwupd|fwupdmgr|qubes_fwupd'
 'qubes\.NotifyUpdates|notify_updates|NotifyUpdates'
 'just-print-progress|print_progress|just_print_progress'
 'kernel-66|kernel-61|stable-6\.6|stable-6\.1[^0-9]'
 'qrexec_repoquery'
 'TemplateSearch'
)
for p in "${pats[@]}"; do
  n=$(timeout 120 grep -rlE --include=*.md --include=*.json --include=*.txt --include=*.log "$p" . 2>/dev/null | wc -l)
  t=$(timeout 120 grep -rlE --include=*.md "$p" /srv/qubes-lab/tracker 2>/dev/null | wc -l)
  echo "PAT [$p] lanes=$n tracker=$t"
  timeout 120 grep -rlE --include=*.md --include=*.json "$p" . 2>/dev/null | cut -d/ -f2 | sort | uniq -c | sort -rn | head -12
  timeout 120 grep -rlE --include=*.md "$p" /srv/qubes-lab/tracker 2>/dev/null | sed 's|/srv/qubes-lab/tracker/||' | head -8
done

