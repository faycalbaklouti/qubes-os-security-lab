#!/bin/bash
uptime
ps -eo pcpu,etimes,user,args --sort=-pcpu | head -n 16 | cut -c1-150
echo; ps -eo comm --no-headers | sort | uniq -c | sort -rn | head -n 8
