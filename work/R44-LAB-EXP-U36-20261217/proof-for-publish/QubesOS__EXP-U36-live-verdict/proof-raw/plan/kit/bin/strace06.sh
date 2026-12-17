f=$1
src=$2
python3 -c 'print("A" * 3950)' > /tmp/line.txt
QREXEC_REMOTE_DOMAIN=$src strace -f -e trace=write -o /tmp/st.txt /usr/lib/qubes/vm-log < /tmp/line.txt > /dev/null
grep -E 'write\([0-9]+,' /tmp/st.txt | grep -v -E 'write\(1,' > /tmp/st-log.txt
echo "write() calls to the log file for one 3,950-byte line: $(wc -l < /tmp/st-log.txt)"
echo "sizes (count, bytes):"
grep -o -E '= [0-9]+$' /tmp/st-log.txt | sort | uniq -c | sort -rn | head -5
: > "$f"
