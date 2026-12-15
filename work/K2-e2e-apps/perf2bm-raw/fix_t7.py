p="/root/e2e/K2/ssh.sh"; s=open(p).read()
i=s.index('t "T7:'); j=s.index("\n", s.index("cmd $B", i))
new = '''t "T7: client B, 8 parallel ssh logins"
cmd $B 'for i in $(seq 8); do ssh target-ed true & done; ok=0; for j in $(jobs -p); do wait $j && ok=$((ok+1)); done; echo "$ok/8 logins ok"'
t "T7b: client B, 20 parallel ssh logins (each login makes two qrexec calls)"
cmd $B 'for i in $(seq 20); do ssh target-ed true & done; ok=0; for j in $(jobs -p); do wait $j && ok=$((ok+1)); done; echo "$ok/20 logins ok"\''''
s=s[:i]+new+s[j:]
open(p,"w").write(s)
