Title: Allow restricting qubesdb write acccess on Linux (QubesOS/qubes-core-qubesdb#72, ArrayBolt3, merged 2026-06-15)

Only uses in the qubes group should be able to modify qubesdb, to prevent some forms of in-VM attacks where a malicious process injects crafted values into qubesdb that are then trusted by other processes in the same VM. For the sake of convenience, this is only done for Linux, Windows remains with a single "socket" for everything.

Closes QubesOS/qubes-issues#10871.
