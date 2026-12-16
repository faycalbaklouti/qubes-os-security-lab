minimal-netvm reduces (userspace) memory usage, but some drivers require
more kernel memory than others. Make the default more reliable, if the
user is lucky enough to use only less memory-hungry drivers, they can
reduce its size.

QubesOS/qubes-issues#10888
