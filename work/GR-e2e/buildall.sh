L=/srv/qubes-lab/runs/completion-20261212/GR-e2e
for t in stock patched; do
 ( for tp in "i386 xen_pvh" "i386 pc" "x86_64 efi" "x86_64 xen"; do
     set -- $tp; bash $L/build.sh $t $1 $2
   done ) > $L/logs/buildall-$t.out 2>&1 &
done
wait
echo ALLDONE
