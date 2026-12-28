#ifndef WINSHIM_RX_H
#define WINSHIM_RX_H

#include "winshim.h"

#undef FORCEINLINE
#define FORCEINLINE inline __attribute__((always_inline))

#define _Out_writes_bytes_(x)
#define _In_reads_bytes_(x)
#define _Inout_updates_bytes_(x)

typedef const char *PCSTR;
typedef char       *PSTR;
typedef ULONG_PTR   KSPIN_LOCK, *PKSPIN_LOCK;
typedef UCHAR       KIRQL, *PKIRQL;

#define DISPATCH_LEVEL 2

typedef struct _KDPC { char opaque[64]; } KDPC, *PKDPC;
typedef struct _KEVENT { char opaque[32]; } KEVENT, *PKEVENT;
typedef struct _PROCESSOR_NUMBER {
    USHORT  Group;
    UCHAR   Number;
    UCHAR   Reserved;
} PROCESSOR_NUMBER, *PPROCESSOR_NUMBER;

typedef void *PINTERFACE;
typedef struct _XENVIF_FRONTEND        *PXENVIF_FRONTEND;
typedef struct _XENVIF_RECEIVER         XENVIF_RECEIVER, *PXENVIF_RECEIVER;
typedef struct _XENBUS_CACHE           *PXENBUS_CACHE;
typedef struct _XENBUS_GNTTAB_CACHE    *PXENBUS_GNTTAB_CACHE;
typedef struct _XENBUS_EVTCHN_CHANNEL  *PXENBUS_EVTCHN_CHANNEL;
typedef struct _XENBUS_DEBUG_CALLBACK  *PXENBUS_DEBUG_CALLBACK;
typedef struct _XENVIF_THREAD          *PXENVIF_THREAD;

typedef struct _XENBUS_GNTTAB_ENTRY {
    unsigned index;
} XENBUS_GNTTAB_ENTRY, *PXENBUS_GNTTAB_ENTRY;

#define MDL_MAPPED_TO_SYSTEM_VA 0x0001

typedef struct _MDL {
    struct _MDL *Next;
    SHORT        Size;
    SHORT        MdlFlags;
    PVOID        MappedSystemVa;
    PVOID        StartVa;
    ULONG        ByteCount;
    ULONG        ByteOffset;
} MDL, *PMDL;

#define FIELD_OFFSET(type, field) ((ULONG)offsetof(type, field))
#define CONTAINING_RECORD(address, type, field) \
    ((type *)((PCHAR)(address) - offsetof(type, field)))

static inline USHORT _byteswap_ushort(USHORT v) { return __builtin_bswap16(v); }
static inline ULONG  _byteswap_ulong(ULONG v)   { return __builtin_bswap32(v); }

#define NTOHS(_Value) _byteswap_ushort((USHORT)(_Value))
#define HTONS(_Value) _byteswap_ushort((USHORT)(_Value))
#define NTOHL(_Value) _byteswap_ulong((ULONG)(_Value))
#define HTONL(_Value) _byteswap_ulong((ULONG)(_Value))

typedef PVOID (*XENBUS_CACHE_GET)(PINTERFACE, PXENBUS_CACHE, BOOLEAN);
typedef VOID  (*XENBUS_CACHE_PUT)(PINTERFACE, PXENBUS_CACHE, PVOID, BOOLEAN);
typedef struct _XENBUS_CACHE_INTERFACE {
    XENBUS_CACHE_GET CacheGet;
    XENBUS_CACHE_PUT CachePut;
} XENBUS_CACHE_INTERFACE, *PXENBUS_CACHE_INTERFACE;

typedef NTSTATUS (*XENBUS_GNTTAB_REVOKE_FOREIGN_ACCESS)(PINTERFACE, PXENBUS_GNTTAB_CACHE,
                                                        BOOLEAN, PXENBUS_GNTTAB_ENTRY);
typedef VOID (*XENBUS_GNTTAB_DESTROY_CACHE)(PINTERFACE, PXENBUS_GNTTAB_CACHE);
typedef struct _XENBUS_GNTTAB_INTERFACE {
    XENBUS_GNTTAB_REVOKE_FOREIGN_ACCESS GnttabRevokeForeignAccess;
    XENBUS_GNTTAB_DESTROY_CACHE         GnttabDestroyCache;
} XENBUS_GNTTAB_INTERFACE, *PXENBUS_GNTTAB_INTERFACE;

typedef VOID (*XENBUS_EVTCHN_CLOSE)(PINTERFACE, PXENBUS_EVTCHN_CHANNEL);
typedef struct _XENBUS_EVTCHN_INTERFACE {
    XENBUS_EVTCHN_CLOSE EvtchnClose;
} XENBUS_EVTCHN_INTERFACE, *PXENBUS_EVTCHN_INTERFACE;

typedef VOID (*XENBUS_DEBUG_TRIGGER)(PINTERFACE, PXENBUS_DEBUG_CALLBACK);
typedef VOID (*XENBUS_DEBUG_DEREGISTER)(PINTERFACE, PXENBUS_DEBUG_CALLBACK);
typedef struct _XENBUS_DEBUG_INTERFACE {
    XENBUS_DEBUG_TRIGGER    DebugTrigger;
    XENBUS_DEBUG_DEREGISTER DebugDeregister;
} XENBUS_DEBUG_INTERFACE, *PXENBUS_DEBUG_INTERFACE;

typedef struct _XENBUS_STORE_INTERFACE {
    int unused;
} XENBUS_STORE_INTERFACE, *PXENBUS_STORE_INTERFACE;

struct _XENVIF_PACKET_HEADER_V1 {
    ULONG   Offset;
    ULONG   Length;
};

#ifdef WINSHIM_RX_TCPIP
#pragma pack(push, 1)

typedef struct _ETHERNET_ADDRESS {
    UCHAR   Byte[6];
} ETHERNET_ADDRESS, *PETHERNET_ADDRESS;

typedef struct _ETHERNET_UNTAGGED_HEADER {
    ETHERNET_ADDRESS    DestinationAddress;
    ETHERNET_ADDRESS    SourceAddress;
    USHORT              TypeOrLength;
} ETHERNET_UNTAGGED_HEADER, *PETHERNET_UNTAGGED_HEADER;

#define ETHERTYPE_IPV4 0x0800
#define ETHERTYPE_IPV6 0x86DD

typedef struct _IPV4_ADDRESS {
    union {
        ULONG   Dword[1];
        UCHAR   Byte[4];
    };
} IPV4_ADDRESS, *PIPV4_ADDRESS;

typedef struct _IPV4_HEADER {
    UCHAR           HeaderLength:4;
    UCHAR           Version:4;
    UCHAR           TypeOfService;
    USHORT          PacketLength;
    USHORT          PacketID;
    USHORT          FragmentOffsetAndFlags;
    UCHAR           TimeToLive;
    UCHAR           Protocol;
    USHORT          Checksum;
    IPV4_ADDRESS    SourceAddress;
    IPV4_ADDRESS    DestinationAddress;
} IPV4_HEADER, *PIPV4_HEADER;

typedef struct _IPV6_ADDRESS {
    union {
        ULONG   Dword[4];
        USHORT  Word[8];
        UCHAR   Byte[16];
    };
} IPV6_ADDRESS, *PIPV6_ADDRESS;

typedef struct _IPV6_HEADER {
    union {
        struct {
            UCHAR   __Pad:4;
            UCHAR   Version:4;
        };
        ULONG       VCF;
    };
    USHORT          PayloadLength;
    UCHAR           NextHeader;
    UCHAR           HopLimit;
    IPV6_ADDRESS    SourceAddress;
    IPV6_ADDRESS    DestinationAddress;
} IPV6_HEADER, *PIPV6_HEADER;

typedef union _IP_HEADER {
    struct {
        UCHAR   __Pad:4;
        UCHAR   Version:4;
    };
    IPV4_HEADER Version4;
    IPV6_HEADER Version6;
} IP_HEADER, *PIP_HEADER;

typedef struct _TCP_HEADER {
    USHORT  SourcePort;
    USHORT  DestinationPort;
    ULONG   Seq;
    ULONG   Ack;
    UCHAR   Reserved:4;
    UCHAR   HeaderLength:4;
    UCHAR   Flags;
    USHORT  Window;
    USHORT  Checksum;
    USHORT  UrgentPointer;
} TCP_HEADER, *PTCP_HEADER;

#define TCP_FIN   0x01
#define TCP_SYN   0x02
#define TCP_RST   0x04
#define TCP_PSH   0x08
#define TCP_ACK   0x10
#define TCP_URG   0x20
#define TCP_ECE   0x40
#define TCP_CWR   0x80

#pragma pack(pop)

_Static_assert(sizeof (ETHERNET_UNTAGGED_HEADER) == 14, "Ethernet header size");
_Static_assert(sizeof (IPV4_HEADER) == 20, "IPv4 header size");
_Static_assert(sizeof (IPV6_HEADER) == 40, "IPv6 header size");
_Static_assert(sizeof (TCP_HEADER) == 20, "TCP header size");
#endif

#endif
