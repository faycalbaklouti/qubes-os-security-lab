
exec > >(tee logs/pol-2-rpc-policy.log) 2>&1
P=/root/completion-20261212/EXP-U28/u28pol.py
echo "== pol-2 rpc-policy.rst three arms $(date -u +%FT%TZ) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"; rpm -q qubes-core-qrexec-dom0
qvm-tags work list | grep -x work; qvm-tags e2e-u28-work2 list | grep -x work; qvm-tags untrusted list | grep -x work || echo "untrusted: no work tag"
REQ=('qubes.Filecopy + work e2e-u28-work2' 'qubes.Filecopy + work untrusted' 'qubes.Filecopy + untrusted work' 'qubes.Filecopy + work @default')
echo "-- expected per the page text: work->work2 ALLOW, work->untrusted DENY, untrusted->work DENY, work->@default ASK (choices: work qubes only)"
L=/etc/qubes-rpc/policy/qubes.FileCopy; N=/etc/qubes/policy.d/30-user.policy
echo; echo "######## ARM 1: page as written ($L)"
printf '@tag:work   @default    ask\n@tag:work   @tag:work   allow\n@tag:work   @anyvm      deny\n@anyvm      @tag:work   deny\n@anyvm      @anyvm      ask\n' > $L
$P "${REQ[@]}" 2>/dev/null; rm -f $L
echo; echo "######## ARM 2: patched page ($N, R4.1+ format, qubes.Filecopy)"
printf 'qubes.Filecopy  *  @tag:work  @default   ask\nqubes.Filecopy  *  @tag:work  @tag:work  allow\nqubes.Filecopy  *  @tag:work  @anyvm     deny\nqubes.Filecopy  *  @anyvm     @tag:work  deny\n' > $N
qubes-policy-lint $N && echo LINT_OK
$P "${REQ[@]}" 2>/dev/null
echo "-- page claim: 'If the first row was commented out ... qvm-copy would terminate immediately with Request refused'"
sed -i '1s/^/#/' $N; $P 'qubes.Filecopy + work @default' 2>/dev/null; rm -f $N
echo; echo "######## ARM 3: page's file restored (patch reverted)"
printf '@tag:work   @default    ask\n@tag:work   @tag:work   allow\n@tag:work   @anyvm      deny\n@anyvm      @tag:work   deny\n@anyvm      @anyvm      ask\n' > $L
$P "${REQ[@]}" 2>/dev/null; rm -f $L
echo; echo "-- live: what qvm-copy actually calls (service name in the agent)"
qvm-run -p work 'grep -h -o "qubes\.Filecopy\|qubes\.FileCopy" /usr/bin/qvm-copy /usr/lib/qubes/qvm-copy-to-vm* 2>/dev/null | sort | uniq -c; ls /etc/qubes-rpc/ | grep -i filecopy' < /dev/null
