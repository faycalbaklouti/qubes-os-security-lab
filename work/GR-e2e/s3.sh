L=/srv/qubes-lab/runs/completion-20261212/GR-e2e
mkdir -p $L/logs $L/build
for t in stock patched; do
  f=$L/$t/grub-core/kern/xen/cmdline.c
  grep -q E2E-HOOK $f && continue
  sed -i "/#include <grub\/err.h>/r $L/e2e-hook.c" $f
  sed -i 's/^  ps.current_word_len = PARSER_BASE_WORD_SIZE;$/  e2e_hook_init ();\n&/' $f
  grep -c e2e_ $f
  git -C $L/$t diff --stat
done
