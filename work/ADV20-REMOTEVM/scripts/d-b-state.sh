xl list; xl info | grep -E 'total_memory|free_memory'
qvm-ls --raw-data --fields NAME,CLASS,STATE,MEMORY,MAXMEM | grep -v Halted
free -m | head -2
pgrep -af 'qvm-run|qvm-start' | cut -c1-160
