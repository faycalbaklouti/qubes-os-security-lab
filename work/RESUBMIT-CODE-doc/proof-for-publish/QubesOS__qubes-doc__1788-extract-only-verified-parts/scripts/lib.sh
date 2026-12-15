S=$W/scripts
IMG=localhost/restore-test
hdr() { echo; echo "######## $*"; }
steps() {
  local workdir=$1 backupfile=$2 cmds=$3 which_steps=$4 pass=${5:-pass}
  mkdir -p $W/$workdir
  podman run --rm --network none -v $W:/data -v $W/$pass:/pass:ro -w /data/$workdir $IMG bash /data/scripts/run-steps.sh /data/$backupfile /data/cmds/$cmds $which_steps 2>&1
}
typed() {
  local workdir=$1 shell=$2 cmdfile=$3
  podman run --rm --network none -v $W:/data -v $W/pass:/pass:ro -w /data/$workdir $IMG $shell /data/scripts/typed.sh /data/cmds/$cmdfile 2>&1
}
files_in_image() {
  podman run --rm --network none -v $W:/data $IMG sh -c "rm -rf /tmp/d; mkdir /tmp/d; for f in notes.txt text.b64 random.bin; do debugfs -R \"dump /home/user/\$f /tmp/d/\$f\" /data/$1 >/dev/null 2>&1; done; cd /tmp/d; sha256sum notes.txt text.b64 random.bin 2>&1"
}
flip() { python3 $S/flip.py "$@"; }
image_state() {
  local ref=$1 img=$2
  if [ -e $img ]; then
    echo "private.img written, $(stat -c %s $img) of $(stat -c %s $ref) bytes, $(cmp -l $ref $img 2>/dev/null | wc -l) byte(s) differ"
  else
    echo "no private.img"
  fi
}
trial() {
  local backup=$1 vm=$2 part=$3 variant=$4 ref=$5 label=$6 i=$7 seed=$8 t=t-$6
  local F OFF st msgs img cst cmsgs cimg
  F=$(flip $backup $vm/private.img.$part.enc random $((i % 8)) $seed); OFF=$(echo "$F" | sed -n 's/.*offset_in_member=\([0-9]*\).*/\1/p')
  rm -rf $t; mkdir $t; cp $ref/backup-header $ref/qubes.xml $t/
  steps $t $backup page/$variant 8 > trials/$label-$i-page.txt
  st=$(sed -n 's/^\[step 8 exit status \([0-9]*\)\]/\1/p' trials/$label-$i-page.txt)
  msgs=$(grep -E '^(scrypt|gzip|bzip2|tar):' trials/$label-$i-page.txt | sed -e 's/^gzip: stdin: /gzip: /' | sort -u | tr '\n' ';')
  img=$(image_state $ref/$vm/private.img $t/$vm/private.img)
  rm -rf $t; mkdir $t; cp $ref/backup-header $ref/qubes.xml $t/
  steps $t $backup changed/$variant 8 > trials/$label-$i-changed.txt
  cst=$(sed -n 's/^\[step 8 exit status \([0-9]*\)\]/\1/p' trials/$label-$i-changed.txt)
  cmsgs=$(grep -E '^(scrypt|gzip|bzip2|tar):' trials/$label-$i-changed.txt | sed -e 's/^gzip: stdin: /gzip: /' | sort -u | tr '\n' ';')
  cimg=$(image_state $ref/$vm/private.img $t/$vm/private.img)
  printf 'run %2d  bit %d of byte %-9s  page as written: exit %s, %s | %s\n' $i $((i % 8)) "$OFF" "$st" "$img" "$msgs"
  printf '        %-28s  with this change: exit %s, %s | %s\n' "" "$cst" "$cimg" "$cmsgs"
  LASTST=$st; LASTIMG=$img; LASTCST=$cst; LASTCIMG=$cimg
  flip $backup $vm/private.img.$part.enc $OFF $((i % 8)) > /dev/null
  rm -rf $t
}
series() {
  local backup=$1 vm=$2 part=$3 variant=$4 ref=$5 label=$6 count=$7 seedbase=$8
  local i p0=0 pmod=0 c0=0 cmod=0 cnone=0
  for i in $(seq 1 $count); do
    trial $backup $vm $part $variant $ref $label $i $((seedbase + i))
    [ "$LASTST" = 0 ] && p0=$((p0+1))
    case "$LASTIMG" in *", 0 byte(s) differ"|"no private.img") ;; *) pmod=$((pmod+1));; esac
    [ "$LASTCST" = 0 ] && c0=$((c0+1))
    case "$LASTCIMG" in "no private.img") cnone=$((cnone+1));; *", 0 byte(s) differ") ;; *) cmod=$((cmod+1));; esac
  done
  echo "summary: $count runs; page as written: changed data in private.img in $pmod, exit 0 in $p0; with this change: changed data in private.img in $cmod, exit 0 in $c0, no private.img in $cnone, a shortened private.img without a changed byte in $((count - cnone - cmod))"
}
