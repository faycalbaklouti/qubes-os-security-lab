#!/usr/bin/python3
# apply the finding-01 fix to src/xenvif/receiver.c of the checked-out tree (idempotent)
import sys
p = "src/xenvif/receiver.c"
s = open(p, newline="").read()
nl = "\r\n" if "\r\n" in s else "\n"
a = "    Packet->Mdl.Next = NULL;" + nl + nl + "    ASSERT(Packet->Mdl.MdlFlags & MDL_MAPPED_TO_SYSTEM_VA);" + nl + "    InfoVa = Packet->Mdl.MappedSystemVa;" + nl + "    ASSERT(InfoVa != NULL);" + nl + nl + "    InfoVa += Packet->Offset;" + nl + nl + "    IpHeader = (PIP_HEADER)(InfoVa + Info->IpHeader.Offset);" + nl
i = s.index("ReceiverRingProcessLargePacket(")
j = s.index(a, i)
add1 = ("    Packet->Mdl.Next = NULL;" + nl + nl +
        "    // The backend chose to mark this packet as GSO: check that it is TCP/IP" + nl +
        "    status = STATUS_INVALID_PARAMETER;" + nl +
        "    if (Info->IpHeader.Length == 0 || Info->TcpHeader.Length == 0)" + nl +
        "        goto fail1;" + nl)
s = s[:j] + add1 + s[j + len("    Packet->Mdl.Next = NULL;" + nl):]
b = "    while (Length > 0) {" + nl + "        ULONG                   SegmentSize;"
k = s.index(b, i)
add2 = ("    // The IP header length field came from the backend too and may claim" + nl +
        "    // less than the headers (wrapping Length) or more than the data we hold" + nl +
        "    if (Length > Payload.Length)" + nl +
        "        goto fail1;" + nl + nl)
s = s[:k] + add2 + s[k:]
open(p, "w", newline="").write(s)
