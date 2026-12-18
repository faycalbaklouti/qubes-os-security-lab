# Real austere heap variant (austere.c is compiled as-is).
gcc $CFLAGS -D"__declspec(x)=" $INC -c "$T/src/xencrsh/austere.c" -o "$O/austere.o"
gcc $CFLAGS $INC -I"$O" -c "$H/inquiry_realheap.c" -o "$O/inquiry_realheap.o"
gcc -fsanitize=address,undefined "$O/austere.o" "$O/inquiry_realheap.o" -o "$O/inquiry_realheap"
echo "built $O/inquiry_realheap"
