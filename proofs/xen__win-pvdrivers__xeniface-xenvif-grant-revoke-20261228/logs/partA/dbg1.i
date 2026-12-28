typedef struct _XENBUS_STORE_TRANSACTION XENBUS_STORE_TRANSACTION, *PXENBUS_STORE_TRANSACTION;
typedef struct _XENBUS_STORE_WATCH XENBUS_STORE_WATCH, *PXENBUS_STORE_WATCH;
typedef enum _XENBUS_STORE_PERMISSION_MASK {
    XENBUS_STORE_PERM_NONE = 0,
    XENBUS_STORE_PERM_READ = 1,
    XENBUS_STORE_PERM_WRITE = 2,
} XENBUS_STORE_PERMISSION_MASK;
typedef struct _XENBUS_STORE_PERMISSION {
    USHORT Domain;
    XENBUS_STORE_PERMISSION_MASK Mask;
} XENBUS_STORE_PERMISSION, *PXENBUS_STORE_PERMISSION;
typedef NTSTATUS
(*XENBUS_STORE_ACQUIRE)(
    IN PINTERFACE Interface
    );
typedef VOID
(*XENBUS_STORE_RELEASE)(
    IN PINTERFACE Interface
    );
typedef VOID
(*XENBUS_STORE_FREE)(
    IN PINTERFACE Interface,
    IN PCHAR Buffer
    );
typedef NTSTATUS
(*XENBUS_STORE_READ)(
    IN PINTERFACE Interface,
    IN PXENBUS_STORE_TRANSACTION Transaction OPTIONAL,
    IN PCHAR Prefix OPTIONAL,
    IN PCHAR Node,
    OUT PCHAR *Buffer
    );
typedef NTSTATUS
(*XENBUS_STORE_PRINTF)(
    IN PINTERFACE Interface,
    IN PXENBUS_STORE_TRANSACTION Transaction OPTIONAL,
    IN PCHAR Prefix OPTIONAL,
    IN PCHAR Node,
    IN const CHAR *Format,
    ...
    );
typedef NTSTATUS
(*XENBUS_STORE_REMOVE)(
    IN PINTERFACE Interface,
    IN PXENBUS_STORE_TRANSACTION Transaction OPTIONAL,
    IN PCHAR Prefix OPTIONAL,
    IN PCHAR Node
    );
typedef NTSTATUS
(*XENBUS_STORE_DIRECTORY)(
    IN PINTERFACE Interface,
    IN PXENBUS_STORE_TRANSACTION Transaction OPTIONAL,
    IN PCHAR Prefix OPTIONAL,
    IN PCHAR Node,
    OUT PCHAR *Buffer
    );
typedef NTSTATUS
(*XENBUS_STORE_TRANSACTION_START)(
    IN PINTERFACE Interface,
    OUT PXENBUS_STORE_TRANSACTION *Transaction
    );
typedef NTSTATUS
(*XENBUS_STORE_TRANSACTION_END)(
    IN PINTERFACE Interface,
    IN PXENBUS_STORE_TRANSACTION Transaction,
    IN BOOLEAN Commit
    );
typedef NTSTATUS
(*XENBUS_STORE_WATCH_ADD)(
    IN PINTERFACE Interface,
    IN PCHAR Prefix OPTIONAL,
    IN PCHAR Node,
    IN PKEVENT Event,
    OUT PXENBUS_STORE_WATCH *Watch
    );
typedef NTSTATUS
(*XENBUS_STORE_WATCH_REMOVE)(
    IN PINTERFACE Interface,
    IN PXENBUS_STORE_WATCH Watch
    );
typedef VOID
(*XENBUS_STORE_POLL)(
    IN PINTERFACE Interface
    );
typedef NTSTATUS
(*XENBUS_STORE_PERMISSIONS_SET)(
    IN PINTERFACE Interface,
    IN PXENBUS_STORE_TRANSACTION Transaction OPTIONAL,
    IN PCHAR Prefix OPTIONAL,
    IN PCHAR Node,
    IN PXENBUS_STORE_PERMISSION Permissions,
    IN ULONG NumberPermissions
    );
DEFINE_GUID(GUID_XENBUS_STORE_INTERFACE,
0x86824c3b, 0xd34e, 0x4753, 0xb2, 0x81, 0x2f, 0x1e, 0x3a, 0xd2, 0x14, 0xd7);
struct _XENBUS_STORE_INTERFACE_V2 {
    INTERFACE Interface;
    XENBUS_STORE_ACQUIRE StoreAcquire;
    XENBUS_STORE_RELEASE StoreRelease;
    XENBUS_STORE_FREE StoreFree;
    XENBUS_STORE_READ StoreRead;
    XENBUS_STORE_PRINTF StorePrintf;
    XENBUS_STORE_PERMISSIONS_SET StorePermissionsSet;
    XENBUS_STORE_REMOVE StoreRemove;
    XENBUS_STORE_DIRECTORY StoreDirectory;
    XENBUS_STORE_TRANSACTION_START StoreTransactionStart;
    XENBUS_STORE_TRANSACTION_END StoreTransactionEnd;
    XENBUS_STORE_WATCH_ADD StoreWatchAdd;
    XENBUS_STORE_WATCH_REMOVE StoreWatchRemove;
    XENBUS_STORE_POLL StorePoll;
};
typedef struct _XENBUS_STORE_INTERFACE_V2 XENBUS_STORE_INTERFACE, *PXENBUS_STORE_INTERFACE;
typedef enum _XENBUS_EVTCHN_TYPE {
    XENBUS_EVTCHN_TYPE_INVALID = 0,
    XENBUS_EVTCHN_TYPE_FIXED,
    XENBUS_EVTCHN_TYPE_UNBOUND,
    XENBUS_EVTCHN_TYPE_INTER_DOMAIN,
    XENBUS_EVTCHN_TYPE_VIRQ
} XENBUS_EVTCHN_TYPE, *PXENBUS_EVTCHN_TYPE;
typedef struct _XENBUS_EVTCHN_CHANNEL XENBUS_EVTCHN_CHANNEL, *PXENBUS_EVTCHN_CHANNEL;
typedef NTSTATUS
(*XENBUS_EVTCHN_ACQUIRE)(
    IN PINTERFACE Interface
    );
typedef VOID
(*XENBUS_EVTCHN_RELEASE)(
    IN PINTERFACE Interface
    );
typedef PXENBUS_EVTCHN_CHANNEL
(*XENBUS_EVTCHN_OPEN)(
    IN PINTERFACE Interface,
    IN XENBUS_EVTCHN_TYPE Type,
    IN PKSERVICE_ROUTINE Function,
    IN PVOID Argument OPTIONAL,
    ...
    );
typedef NTSTATUS
(*XENBUS_EVTCHN_BIND)(
    IN PINTERFACE Interface,
    IN PXENBUS_EVTCHN_CHANNEL Channel,
    IN USHORT Group,
    IN UCHAR Number
    );
typedef VOID
(*XENBUS_EVTCHN_UNMASK_V4)(
    IN PINTERFACE Interface,
    IN PXENBUS_EVTCHN_CHANNEL Channel,
    IN BOOLEAN InCallback
    );
typedef BOOLEAN
(*XENBUS_EVTCHN_UNMASK)(
    IN PINTERFACE Interface,
    IN PXENBUS_EVTCHN_CHANNEL Channel,
    IN BOOLEAN InCallback,
    IN BOOLEAN Force
    );
typedef VOID
(*XENBUS_EVTCHN_SEND_V1)(
    IN PINTERFACE Interface,
    IN PXENBUS_EVTCHN_CHANNEL Channel
    );
typedef VOID
(*XENBUS_EVTCHN_SEND)(
    IN PINTERFACE Interface,
    IN PXENBUS_EVTCHN_CHANNEL Channel
    );
typedef VOID
(*XENBUS_EVTCHN_TRIGGER)(
    IN PINTERFACE Interface,
    IN PXENBUS_EVTCHN_CHANNEL Channel
    );
typedef ULONG
(*XENBUS_EVTCHN_GET_COUNT)(
    IN PINTERFACE Interface,
    IN PXENBUS_EVTCHN_CHANNEL Channel
    );
typedef NTSTATUS
(*XENBUS_EVTCHN_WAIT_V5)(
    IN PINTERFACE Interface,
    IN PXENBUS_EVTCHN_CHANNEL Channel,
    IN PLARGE_INTEGER Timeout OPTIONAL
    );
typedef NTSTATUS
(*XENBUS_EVTCHN_WAIT)(
    IN PINTERFACE Interface,
    IN PXENBUS_EVTCHN_CHANNEL Channel,
    IN ULONG Count,
    IN PLARGE_INTEGER Timeout OPTIONAL
    );
typedef ULONG
(*XENBUS_EVTCHN_GET_PORT)(
    IN PINTERFACE Interface,
    IN PXENBUS_EVTCHN_CHANNEL Channel
    );
typedef VOID
(*XENBUS_EVTCHN_CLOSE)(
    IN PINTERFACE Interface,
    IN PXENBUS_EVTCHN_CHANNEL Channel
    );
DEFINE_GUID(GUID_XENBUS_EVTCHN_INTERFACE,
0xbe2440ac, 0x1098, 0x4150, 0xaf, 0x4d, 0x45, 0x2f, 0xad, 0xce, 0xf9, 0x23);
struct _XENBUS_EVTCHN_INTERFACE_V5 {
    INTERFACE Interface;
    XENBUS_EVTCHN_ACQUIRE EvtchnAcquire;
    XENBUS_EVTCHN_RELEASE EvtchnRelease;
    XENBUS_EVTCHN_OPEN EvtchnOpen;
    XENBUS_EVTCHN_BIND EvtchnBind;
    XENBUS_EVTCHN_UNMASK_V4 EvtchnUnmaskVersion4;
    XENBUS_EVTCHN_SEND_V1 EvtchnSendVersion1;
    XENBUS_EVTCHN_TRIGGER EvtchnTrigger;
    XENBUS_EVTCHN_WAIT_V5 EvtchnWaitVersion5;
    XENBUS_EVTCHN_GET_PORT EvtchnGetPort;
    XENBUS_EVTCHN_CLOSE EvtchnClose;
};
struct _XENBUS_EVTCHN_INTERFACE_V6 {
    INTERFACE Interface;
    XENBUS_EVTCHN_ACQUIRE EvtchnAcquire;
    XENBUS_EVTCHN_RELEASE EvtchnRelease;
    XENBUS_EVTCHN_OPEN EvtchnOpen;
    XENBUS_EVTCHN_BIND EvtchnBind;
    XENBUS_EVTCHN_UNMASK_V4 EvtchnUnmaskVersion4;
    XENBUS_EVTCHN_SEND EvtchnSend;
    XENBUS_EVTCHN_TRIGGER EvtchnTrigger;
    XENBUS_EVTCHN_WAIT_V5 EvtchnWaitVersion5;
    XENBUS_EVTCHN_GET_PORT EvtchnGetPort;
    XENBUS_EVTCHN_CLOSE EvtchnClose;
};
struct _XENBUS_EVTCHN_INTERFACE_V7 {
    INTERFACE Interface;
    XENBUS_EVTCHN_ACQUIRE EvtchnAcquire;
    XENBUS_EVTCHN_RELEASE EvtchnRelease;
    XENBUS_EVTCHN_OPEN EvtchnOpen;
    XENBUS_EVTCHN_BIND EvtchnBind;
    XENBUS_EVTCHN_UNMASK_V4 EvtchnUnmaskVersion4;
    XENBUS_EVTCHN_SEND EvtchnSend;
    XENBUS_EVTCHN_TRIGGER EvtchnTrigger;
    XENBUS_EVTCHN_GET_COUNT EvtchnGetCount;
    XENBUS_EVTCHN_WAIT EvtchnWait;
    XENBUS_EVTCHN_GET_PORT EvtchnGetPort;
    XENBUS_EVTCHN_CLOSE EvtchnClose;
};
struct _XENBUS_EVTCHN_INTERFACE_V8 {
    INTERFACE Interface;
    XENBUS_EVTCHN_ACQUIRE EvtchnAcquire;
    XENBUS_EVTCHN_RELEASE EvtchnRelease;
    XENBUS_EVTCHN_OPEN EvtchnOpen;
    XENBUS_EVTCHN_BIND EvtchnBind;
    XENBUS_EVTCHN_UNMASK EvtchnUnmask;
    XENBUS_EVTCHN_SEND EvtchnSend;
    XENBUS_EVTCHN_TRIGGER EvtchnTrigger;
    XENBUS_EVTCHN_GET_COUNT EvtchnGetCount;
    XENBUS_EVTCHN_WAIT EvtchnWait;
    XENBUS_EVTCHN_GET_PORT EvtchnGetPort;
    XENBUS_EVTCHN_CLOSE EvtchnClose;
};
struct _XENBUS_EVTCHN_INTERFACE_V9 {
    INTERFACE Interface;
    XENBUS_EVTCHN_ACQUIRE EvtchnAcquire;
    XENBUS_EVTCHN_RELEASE EvtchnRelease;
    XENBUS_EVTCHN_OPEN EvtchnOpen;
    XENBUS_EVTCHN_BIND EvtchnBind;
    XENBUS_EVTCHN_UNMASK EvtchnUnmask;
    XENBUS_EVTCHN_SEND EvtchnSend;
    XENBUS_EVTCHN_TRIGGER EvtchnTrigger;
    XENBUS_EVTCHN_GET_COUNT EvtchnGetCount;
    XENBUS_EVTCHN_WAIT EvtchnWait;
    XENBUS_EVTCHN_GET_PORT EvtchnGetPort;
    XENBUS_EVTCHN_CLOSE EvtchnClose;
};
typedef struct _XENBUS_EVTCHN_INTERFACE_V9 XENBUS_EVTCHN_INTERFACE, *PXENBUS_EVTCHN_INTERFACE;
typedef struct _XENBUS_CACHE XENBUS_CACHE, *PXENBUS_CACHE;
typedef NTSTATUS
(*XENBUS_CACHE_ACQUIRE)(
    IN PINTERFACE Interface
    );
typedef VOID
(*XENBUS_CACHE_RELEASE)(
    IN PINTERFACE Interface
    );
typedef NTSTATUS
(*XENBUS_CACHE_CTOR)(
    IN PVOID Argument,
    IN PVOID Object
    );
typedef VOID
(*XENBUS_CACHE_DTOR)(
    IN PVOID Argument,
    IN PVOID Object
    );
typedef VOID
(*XENBUS_CACHE_ACQUIRE_LOCK)(
    IN PVOID Argument
    );
typedef VOID
(*XENBUS_CACHE_RELEASE_LOCK)(
    IN PVOID Argument
    );
typedef NTSTATUS
(*XENBUS_CACHE_CREATE_V1)(
    IN PINTERFACE Interface,
    IN const CHAR *Name,
    IN ULONG Size,
    IN ULONG Reservation,
    IN XENBUS_CACHE_CTOR Ctor,
    IN XENBUS_CACHE_DTOR Dtor,
    IN XENBUS_CACHE_ACQUIRE_LOCK AcquireLock,
    IN XENBUS_CACHE_RELEASE_LOCK ReleaseLock,
    IN PVOID Argument OPTIONAL,
    OUT PXENBUS_CACHE *Cache
    );
typedef NTSTATUS
(*XENBUS_CACHE_CREATE)(
    IN PINTERFACE Interface,
    IN const CHAR *Name,
    IN ULONG Size,
    IN ULONG Reservation,
    IN ULONG Cap,
    IN XENBUS_CACHE_CTOR Ctor,
    IN XENBUS_CACHE_DTOR Dtor,
    IN XENBUS_CACHE_ACQUIRE_LOCK AcquireLock,
    IN XENBUS_CACHE_RELEASE_LOCK ReleaseLock,
    IN PVOID Argument OPTIONAL,
    OUT PXENBUS_CACHE *Cache
    );
typedef PVOID
(*XENBUS_CACHE_GET)(
    IN PINTERFACE Interface,
    IN PXENBUS_CACHE Cache,
    IN BOOLEAN Locked
    );
typedef VOID
(*XENBUS_CACHE_PUT)(
    IN PINTERFACE Interface,
    IN PXENBUS_CACHE Cache,
    IN PVOID Object,
    IN BOOLEAN Locked
    );
typedef VOID
(*XENBUS_CACHE_DESTROY)(
    IN PINTERFACE Interface,
    IN PXENBUS_CACHE Cache
    );
DEFINE_GUID(GUID_XENBUS_CACHE_INTERFACE,
0xa98dfd78, 0x416a, 0x4949, 0x92, 0xa5, 0xe0, 0x84, 0xf2, 0xf4, 0xb4, 0x4e);
struct _XENBUS_CACHE_INTERFACE_V1 {
    INTERFACE Interface;
    XENBUS_CACHE_ACQUIRE CacheAcquire;
    XENBUS_CACHE_RELEASE CacheRelease;
    XENBUS_CACHE_CREATE_V1 CacheCreateVersion1;
    XENBUS_CACHE_GET CacheGet;
    XENBUS_CACHE_PUT CachePut;
    XENBUS_CACHE_DESTROY CacheDestroy;
};
struct _XENBUS_CACHE_INTERFACE_V2 {
    INTERFACE Interface;
    XENBUS_CACHE_ACQUIRE CacheAcquire;
    XENBUS_CACHE_RELEASE CacheRelease;
    XENBUS_CACHE_CREATE CacheCreate;
    XENBUS_CACHE_GET CacheGet;
    XENBUS_CACHE_PUT CachePut;
    XENBUS_CACHE_DESTROY CacheDestroy;
};
typedef struct _XENBUS_CACHE_INTERFACE_V2 XENBUS_CACHE_INTERFACE, *PXENBUS_CACHE_INTERFACE;
typedef struct _XENBUS_GNTTAB_ENTRY XENBUS_GNTTAB_ENTRY, *PXENBUS_GNTTAB_ENTRY;
typedef struct _XENBUS_GNTTAB_CACHE XENBUS_GNTTAB_CACHE, *PXENBUS_GNTTAB_CACHE;
typedef NTSTATUS
(*XENBUS_GNTTAB_ACQUIRE)(
    IN PINTERFACE Interface
    );
typedef VOID
(*XENBUS_GNTTAB_RELEASE)(
    IN PINTERFACE Interface
    );
typedef NTSTATUS
(*XENBUS_GNTTAB_CREATE_CACHE_V1)(
    IN PINTERFACE Interface,
    IN const CHAR *Name,
    IN ULONG Reservation,
    IN XENBUS_CACHE_ACQUIRE_LOCK AcquireLock,
    IN XENBUS_CACHE_RELEASE_LOCK ReleaseLock,
    IN PVOID Argument OPTIONAL,
    OUT PXENBUS_GNTTAB_CACHE *Cache
    );
typedef NTSTATUS
(*XENBUS_GNTTAB_CREATE_CACHE)(
    IN PINTERFACE Interface,
    IN const CHAR *Name,
    IN ULONG Reservation,
    IN ULONG Cap,
    IN XENBUS_CACHE_ACQUIRE_LOCK AcquireLock,
    IN XENBUS_CACHE_RELEASE_LOCK ReleaseLock,
    IN PVOID Argument OPTIONAL,
    OUT PXENBUS_GNTTAB_CACHE *Cache
    );
typedef NTSTATUS
(*XENBUS_GNTTAB_PERMIT_FOREIGN_ACCESS)(
    IN PINTERFACE Interface,
    IN PXENBUS_GNTTAB_CACHE Cache,
    IN BOOLEAN Locked,
    IN USHORT Domain,
    IN PFN_NUMBER Pfn,
    IN BOOLEAN ReadOnly,
    OUT PXENBUS_GNTTAB_ENTRY *Entry
    );
typedef NTSTATUS
(*XENBUS_GNTTAB_REVOKE_FOREIGN_ACCESS)(
    IN PINTERFACE Interface,
    IN PXENBUS_GNTTAB_CACHE Cache,
    IN BOOLEAN Locked,
    IN PXENBUS_GNTTAB_ENTRY Entry
    );
typedef ULONG
(*XENBUS_GNTTAB_GET_REFERENCE)(
    IN PINTERFACE Interface,
    IN PXENBUS_GNTTAB_ENTRY Entry
    );
typedef NTSTATUS
(*XENBUS_GNTTAB_QUERY_REFERENCE)(
    IN PINTERFACE Interface,
    IN ULONG Reference,
    OUT PPFN_NUMBER Pfn OPTIONAL,
    OUT PBOOLEAN ReadOnly OPTIONAL
    );
typedef VOID
(*XENBUS_GNTTAB_DESTROY_CACHE)(
    IN PINTERFACE Interface,
    IN PXENBUS_GNTTAB_CACHE Cache
    );
typedef NTSTATUS
(*XENBUS_GNTTAB_MAP_FOREIGN_PAGES)(
    IN PINTERFACE Interface,
    IN USHORT Domain,
    IN ULONG NumberPages,
    IN PULONG References,
    IN BOOLEAN ReadOnly,
    OUT PHYSICAL_ADDRESS *Address
    );
typedef NTSTATUS
(*XENBUS_GNTTAB_UNMAP_FOREIGN_PAGES)(
    IN PINTERFACE Interface,
    IN PHYSICAL_ADDRESS Address
    );
DEFINE_GUID(GUID_XENBUS_GNTTAB_INTERFACE,
0x763679c5, 0xe5c2, 0x4a6d, 0x8b, 0x88, 0x6b, 0xb0, 0x2e, 0xc4, 0x2d, 0x8e);
struct _XENBUS_GNTTAB_INTERFACE_V2 {
    INTERFACE Interface;
    XENBUS_GNTTAB_ACQUIRE GnttabAcquire;
    XENBUS_GNTTAB_RELEASE GnttabRelease;
    XENBUS_GNTTAB_CREATE_CACHE_V1 GnttabCreateCacheVersion1;
    XENBUS_GNTTAB_PERMIT_FOREIGN_ACCESS GnttabPermitForeignAccess;
    XENBUS_GNTTAB_REVOKE_FOREIGN_ACCESS GnttabRevokeForeignAccess;
    XENBUS_GNTTAB_GET_REFERENCE GnttabGetReference;
    XENBUS_GNTTAB_DESTROY_CACHE GnttabDestroyCache;
    XENBUS_GNTTAB_MAP_FOREIGN_PAGES GnttabMapForeignPages;
    XENBUS_GNTTAB_UNMAP_FOREIGN_PAGES GnttabUnmapForeignPages;
};
struct _XENBUS_GNTTAB_INTERFACE_V3 {
    INTERFACE Interface;
    XENBUS_GNTTAB_ACQUIRE GnttabAcquire;
    XENBUS_GNTTAB_RELEASE GnttabRelease;
    XENBUS_GNTTAB_CREATE_CACHE_V1 GnttabCreateCacheVersion1;
    XENBUS_GNTTAB_PERMIT_FOREIGN_ACCESS GnttabPermitForeignAccess;
    XENBUS_GNTTAB_REVOKE_FOREIGN_ACCESS GnttabRevokeForeignAccess;
    XENBUS_GNTTAB_GET_REFERENCE GnttabGetReference;
    XENBUS_GNTTAB_QUERY_REFERENCE GnttabQueryReference;
    XENBUS_GNTTAB_DESTROY_CACHE GnttabDestroyCache;
    XENBUS_GNTTAB_MAP_FOREIGN_PAGES GnttabMapForeignPages;
    XENBUS_GNTTAB_UNMAP_FOREIGN_PAGES GnttabUnmapForeignPages;
};
struct _XENBUS_GNTTAB_INTERFACE_V4 {
    INTERFACE Interface;
    XENBUS_GNTTAB_ACQUIRE GnttabAcquire;
    XENBUS_GNTTAB_RELEASE GnttabRelease;
    XENBUS_GNTTAB_CREATE_CACHE GnttabCreateCache;
    XENBUS_GNTTAB_PERMIT_FOREIGN_ACCESS GnttabPermitForeignAccess;
    XENBUS_GNTTAB_REVOKE_FOREIGN_ACCESS GnttabRevokeForeignAccess;
    XENBUS_GNTTAB_GET_REFERENCE GnttabGetReference;
    XENBUS_GNTTAB_QUERY_REFERENCE GnttabQueryReference;
    XENBUS_GNTTAB_DESTROY_CACHE GnttabDestroyCache;
    XENBUS_GNTTAB_MAP_FOREIGN_PAGES GnttabMapForeignPages;
    XENBUS_GNTTAB_UNMAP_FOREIGN_PAGES GnttabUnmapForeignPages;
};
typedef struct _XENBUS_GNTTAB_INTERFACE_V4 XENBUS_GNTTAB_INTERFACE, *PXENBUS_GNTTAB_INTERFACE;
typedef enum _XENBUS_SUSPEND_CALLBACK_TYPE {
    SUSPEND_CALLBACK_TYPE_INVALID = 0,
    SUSPEND_CALLBACK_EARLY,
    SUSPEND_CALLBACK_LATE
} XENBUS_SUSPEND_CALLBACK_TYPE, *PXENBUS_SUSPEND_CALLBACK_TYPE;
typedef struct _XENBUS_SUSPEND_CALLBACK XENBUS_SUSPEND_CALLBACK, *PXENBUS_SUSPEND_CALLBACK;
typedef NTSTATUS
(*XENBUS_SUSPEND_ACQUIRE)(
    IN PINTERFACE Interface
    );
typedef VOID
(*XENBUS_SUSPEND_RELEASE)(
    IN PINTERFACE Interface
    );
typedef VOID
(*XENBUS_SUSPEND_FUNCTION)(
    IN PVOID Argument
    );
typedef NTSTATUS
(*XENBUS_SUSPEND_REGISTER)(
    IN PINTERFACE Interface,
    IN XENBUS_SUSPEND_CALLBACK_TYPE Type,
    IN XENBUS_SUSPEND_FUNCTION Function,
    IN PVOID Argument OPTIONAL,
    OUT PXENBUS_SUSPEND_CALLBACK *Callback
    );
typedef VOID
(*XENBUS_SUSPEND_DEREGISTER)(
    IN PINTERFACE Interface,
    IN PXENBUS_SUSPEND_CALLBACK Callback
    );
typedef NTSTATUS
(*XENBUS_SUSPEND_TRIGGER)(
    IN PINTERFACE Interface
    );
typedef ULONG
(*XENBUS_SUSPEND_GET_COUNT)(
    IN PINTERFACE Interface
    );
DEFINE_GUID(GUID_XENBUS_SUSPEND_INTERFACE,
0x554f2af, 0xb510, 0x4c71, 0xac, 0x3, 0x1c, 0x50, 0x3e, 0x39, 0x42, 0x38);
struct _XENBUS_SUSPEND_INTERFACE_V1 {
    INTERFACE Interface;
    XENBUS_SUSPEND_ACQUIRE Acquire;
    XENBUS_SUSPEND_RELEASE Release;
    XENBUS_SUSPEND_REGISTER Register;
    XENBUS_SUSPEND_DEREGISTER Deregister;
    XENBUS_SUSPEND_TRIGGER Trigger;
    XENBUS_SUSPEND_GET_COUNT GetCount;
};
typedef struct _XENBUS_SUSPEND_INTERFACE_V1 XENBUS_SUSPEND_INTERFACE, *PXENBUS_SUSPEND_INTERFACE;
typedef NTSTATUS
(*XENBUS_SHARED_INFO_ACQUIRE)(
    IN PINTERFACE Interface
    );
typedef VOID
(*XENBUS_SHARED_INFO_RELEASE)(
    IN PINTERFACE Interface
    );
typedef BOOLEAN
(*XENBUS_SHARED_INFO_UPCALL_SUPPORTED)(
    IN PINTERFACE Interface,
    IN ULONG Index
    );
typedef BOOLEAN
(*XENBUS_SHARED_INFO_UPCALL_PENDING)(
    IN PINTERFACE Interface,
    IN ULONG Index
    );
typedef BOOLEAN
(*XENBUS_SHARED_INFO_EVENT)(
    IN PVOID Argument,
    IN ULONG Port
    );
typedef BOOLEAN
(*XENBUS_SHARED_INFO_EVTCHN_POLL)(
    IN PINTERFACE Interface,
    IN ULONG Index,
    IN XENBUS_SHARED_INFO_EVENT Event,
    IN PVOID Argument
    );
typedef VOID
(*XENBUS_SHARED_INFO_EVTCHN_ACK)(
    IN PINTERFACE Interface,
    IN ULONG Port
    );
typedef VOID
(*XENBUS_SHARED_INFO_EVTCHN_MASK)(
    IN PINTERFACE Interface,
    IN ULONG Port
    );
typedef BOOLEAN
(*XENBUS_SHARED_INFO_EVTCHN_UNMASK)(
    IN PINTERFACE Interface,
    IN ULONG Port
    );
typedef LARGE_INTEGER
(*XENBUS_SHARED_INFO_GET_TIME_V2)(
    IN PINTERFACE Interface
    );
typedef VOID
(*XENBUS_SHARED_INFO_GET_TIME)(
    IN PINTERFACE Interface,
    OUT PLARGE_INTEGER Time,
    OUT PBOOLEAN Local
    );
DEFINE_GUID(GUID_XENBUS_SHARED_INFO_INTERFACE,
0x7e73c34f, 0x1640, 0x4649, 0xa8, 0xf3, 0x26, 0x3b, 0xc9, 0x30, 0xa0, 0x4);
struct _XENBUS_SHARED_INFO_INTERFACE_V2 {
    INTERFACE Interface;
    XENBUS_SHARED_INFO_ACQUIRE SharedInfoAcquire;
    XENBUS_SHARED_INFO_RELEASE SharedInfoRelease;
    XENBUS_SHARED_INFO_UPCALL_PENDING SharedInfoUpcallPending;
    XENBUS_SHARED_INFO_EVTCHN_POLL SharedInfoEvtchnPoll;
    XENBUS_SHARED_INFO_EVTCHN_ACK SharedInfoEvtchnAck;
    XENBUS_SHARED_INFO_EVTCHN_MASK SharedInfoEvtchnMask;
    XENBUS_SHARED_INFO_EVTCHN_UNMASK SharedInfoEvtchnUnmask;
    XENBUS_SHARED_INFO_GET_TIME_V2 SharedInfoGetTimeVersion2;
};
struct _XENBUS_SHARED_INFO_INTERFACE_V3 {
    INTERFACE Interface;
    XENBUS_SHARED_INFO_ACQUIRE SharedInfoAcquire;
    XENBUS_SHARED_INFO_RELEASE SharedInfoRelease;
    XENBUS_SHARED_INFO_UPCALL_PENDING SharedInfoUpcallPending;
    XENBUS_SHARED_INFO_EVTCHN_POLL SharedInfoEvtchnPoll;
    XENBUS_SHARED_INFO_EVTCHN_ACK SharedInfoEvtchnAck;
    XENBUS_SHARED_INFO_EVTCHN_MASK SharedInfoEvtchnMask;
    XENBUS_SHARED_INFO_EVTCHN_UNMASK SharedInfoEvtchnUnmask;
    XENBUS_SHARED_INFO_GET_TIME SharedInfoGetTime;
};
struct _XENBUS_SHARED_INFO_INTERFACE_V4 {
    INTERFACE Interface;
    XENBUS_SHARED_INFO_ACQUIRE SharedInfoAcquire;
    XENBUS_SHARED_INFO_RELEASE SharedInfoRelease;
    XENBUS_SHARED_INFO_UPCALL_SUPPORTED SharedInfoUpcallSupported;
    XENBUS_SHARED_INFO_UPCALL_PENDING SharedInfoUpcallPending;
    XENBUS_SHARED_INFO_EVTCHN_POLL SharedInfoEvtchnPoll;
    XENBUS_SHARED_INFO_EVTCHN_ACK SharedInfoEvtchnAck;
    XENBUS_SHARED_INFO_EVTCHN_MASK SharedInfoEvtchnMask;
    XENBUS_SHARED_INFO_EVTCHN_UNMASK SharedInfoEvtchnUnmask;
    XENBUS_SHARED_INFO_GET_TIME SharedInfoGetTime;
};
typedef struct _XENBUS_SHARED_INFO_INTERFACE_V4 XENBUS_SHARED_INFO_INTERFACE, *PXENBUS_SHARED_INFO_INTERFACE;
typedef enum _DEVICE_OBJECT_TYPE {
    PHYSICAL_DEVICE_OBJECT = 'ODP',
    FUNCTION_DEVICE_OBJECT = 'ODF'
} DEVICE_OBJECT_TYPE, *PDEVICE_OBJECT_TYPE;
typedef enum _DEVICE_PNP_STATE {
    Invalid = 0,
    Added,
    Started,
    StopPending,
    Stopped,
    RemovePending,
    SurpriseRemovePending,
    Deleted
} DEVICE_PNP_STATE, *PDEVICE_PNP_STATE;
typedef struct _XENIFACE_THREAD XENIFACE_THREAD, *PXENIFACE_THREAD;
typedef NTSTATUS (*XENIFACE_THREAD_FUNCTION)(PXENIFACE_THREAD, PVOID);
__drv_requiresIRQL(PASSIVE_LEVEL)
extern NTSTATUS
ThreadCreate(
    IN XENIFACE_THREAD_FUNCTION Function,
    IN PVOID Context,
    OUT PXENIFACE_THREAD *Thread
    );
extern PKEVENT
ThreadGetEvent(
    IN PXENIFACE_THREAD Self
    );
extern BOOLEAN
ThreadIsAlerted(
    IN PXENIFACE_THREAD Self
    );
extern VOID
ThreadWake(
    IN PXENIFACE_THREAD Thread
    );
extern VOID
ThreadAlert(
    IN PXENIFACE_THREAD Thread
    );
extern VOID
ThreadJoin(
    IN PXENIFACE_THREAD Thread
    );
typedef __builtin_va_list __gnuc_va_list;
typedef __gnuc_va_list va_list;
#pragma warning(disable:4127)
static __inline VOID
__Error(
    IN const CHAR *Prefix,
    IN const CHAR *Format,
    ...
    )
{
    va_list Arguments;
    __builtin_va_start(Arguments,Format);
#pragma prefast(suppress:6001)
    vDbgPrintExWithPrefix(Prefix,
                          DPFLTR_IHVDRIVER_ID,
                          DPFLTR_ERROR_LEVEL,
                          Format,
                          Arguments);
    __builtin_va_end(Arguments);
}
static __inline VOID
__Warning(
    IN const CHAR *Prefix,
    IN const CHAR *Format,
    ...
    )
{
    va_list Arguments;
    __builtin_va_start(Arguments,Format);
#pragma prefast(suppress:6001)
    vDbgPrintExWithPrefix(Prefix,
                          DPFLTR_IHVDRIVER_ID,
                          DPFLTR_WARNING_LEVEL,
                          Format,
                          Arguments);
    __builtin_va_end(Arguments);
}
static __inline VOID
__Trace(
    IN const CHAR *Prefix,
    IN const CHAR *Format,
    ...
    )
{
    va_list Arguments;
    __builtin_va_start(Arguments,Format);
#pragma prefast(suppress:6001)
    vDbgPrintExWithPrefix(Prefix,
                          DPFLTR_IHVDRIVER_ID,
                          DPFLTR_TRACE_LEVEL,
                          Format,
                          Arguments);
    __builtin_va_end(Arguments);
}
static __inline VOID
__Info(
    IN const CHAR *Prefix,
    IN const CHAR *Format,
    ...
    )
{
    va_list Arguments;
    __builtin_va_start(Arguments,Format);
#pragma prefast(suppress:6001)
    vDbgPrintExWithPrefix(Prefix,
                          DPFLTR_IHVDRIVER_ID,
                          DPFLTR_INFO_LEVEL,
                          Format,
                          Arguments);
    __builtin_va_end(Arguments);
}
static FORCEINLINE VOID
__Bug(
    IN ULONG Code,
    IN ULONG_PTR Parameter1,
    IN ULONG_PTR Parameter2,
    IN ULONG_PTR Parameter3,
    IN ULONG_PTR Parameter4
    )
{
#pragma prefast(suppress:28159)
    KeBugCheckEx(Code,
                 Parameter1,
                 Parameter2,
                 Parameter3,
                 Parameter4);
}
static __inline BOOLEAN
_IsZeroMemory(
    IN const PCHAR Caller,
    IN const PCHAR Name,
    IN PVOID Buffer,
    IN ULONG Length
    )
{
    ULONG Offset;
    Offset = 0;
    while (Offset < Length) {
        if (*((PUCHAR)Buffer + Offset) != 0) {
            __Error("PROJECT" "|" __FUNCTION__ ": ", "%s: non-zero byte in %s (0x%p+0x%x)\n", Caller, Name, Buffer, Offset);
            return 0;
        }
        Offset++;
    }
    return 1;
}
typedef struct _XENIFACE_MUTEX {
    PKTHREAD Owner;
    KEVENT Event;
} XENIFACE_MUTEX, *PXENIFACE_MUTEX;
static FORCEINLINE VOID
InitializeMutex(
    IN PXENIFACE_MUTEX Mutex
    )
{
    RtlZeroMemory(Mutex, sizeof (XENIFACE_MUTEX));
    KeInitializeEvent(&Mutex->Event, SynchronizationEvent, 1);
}
static FORCEINLINE VOID
__drv_maxIRQL(PASSIVE_LEVEL)
AcquireMutex(
    IN PXENIFACE_MUTEX Mutex
    )
{
    (VOID) KeWaitForSingleObject(&Mutex->Event,
                                 Executive,
                                 KernelMode,
                                 0,
                                 NULL);
    do { PVOID _Lval = (PVOID)(Mutex->Owner); PVOID _Rval = (PVOID)(NULL); if (!(_Lval == _Rval)) { __Error("PROJECT" "|" __FUNCTION__ ": ", "%s = %p\n", "Mutex->Owner", _Lval); __Error("PROJECT" "|" __FUNCTION__ ": ", "%s = %p\n", "NULL", _Rval); do { ((!((Mutex->Owner) == (NULL))) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "(Mutex->Owner) == (NULL)" "\n"), , 0, 0) : 1); ; } while (0); } } while (0);
    Mutex->Owner = KeGetCurrentThread();
}
static FORCEINLINE VOID
__drv_maxIRQL(PASSIVE_LEVEL)
ReleaseMutex(
    IN PXENIFACE_MUTEX Mutex
    )
{
    do { PVOID _Lval = (PVOID)(Mutex->Owner); PVOID _Rval = (PVOID)(KeGetCurrentThread()); if (!(_Lval == _Rval)) { __Error("PROJECT" "|" __FUNCTION__ ": ", "%s = %p\n", "Mutex->Owner", _Lval); __Error("PROJECT" "|" __FUNCTION__ ": ", "%s = %p\n", "KeGetCurrentThread()", _Rval); do { ((!((Mutex->Owner) == (KeGetCurrentThread()))) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "(Mutex->Owner) == (KeGetCurrentThread())" "\n"), , 0, 0) : 1); ; } while (0); } } while (0);
    Mutex->Owner = NULL;
    KeSetEvent(&Mutex->Event, IO_NO_INCREMENT, 0);
}
typedef enum _FDO_RESOURCE_TYPE {
    MEMORY_RESOURCE = 0,
    INTERRUPT_RESOURCE,
    RESOURCE_COUNT
} FDO_RESOURCE_TYPE, *PFDO_RESOURCE_TYPE;
typedef struct _FDO_RESOURCE {
    CM_PARTIAL_RESOURCE_DESCRIPTOR Raw;
    CM_PARTIAL_RESOURCE_DESCRIPTOR Translated;
} FDO_RESOURCE, *PFDO_RESOURCE;
typedef struct _XENIFACE_FDO {
    struct _XENIFACE_DX *Dx;
    PDEVICE_OBJECT LowerDeviceObject;
    PDEVICE_OBJECT PhysicalDeviceObject;
    DEVICE_CAPABILITIES LowerDeviceCapabilities;
    ULONG Usage[DeviceUsageTypeDumpFile + 1];
    BOOLEAN NotDisableable;
    PXENIFACE_THREAD SystemPowerThread;
    PIRP SystemPowerIrp;
    PXENIFACE_THREAD DevicePowerThread;
    PIRP DevicePowerIrp;
    XENIFACE_MUTEX Mutex;
    ULONG References;
    FDO_RESOURCE Resource[RESOURCE_COUNT];
    XENBUS_STORE_INTERFACE StoreInterface;
    XENBUS_SUSPEND_INTERFACE SuspendInterface;
    XENBUS_SHARED_INFO_INTERFACE SharedInfoInterface;
    XENBUS_EVTCHN_INTERFACE EvtchnInterface;
    XENBUS_GNTTAB_INTERFACE GnttabInterface;
    PXENBUS_SUSPEND_CALLBACK SuspendCallbackLate;
    BOOLEAN InterfacesAcquired;
    KSPIN_LOCK StoreWatchLock;
    LIST_ENTRY StoreWatchList;
    KSPIN_LOCK EvtchnLock;
    LIST_ENTRY EvtchnList;
    KSPIN_LOCK SuspendLock;
    LIST_ENTRY SuspendList;
    KSPIN_LOCK GnttabCacheLock;
    IO_CSQ IrpQueue;
    KSPIN_LOCK IrpQueueLock;
    LIST_ENTRY IrpList;
    PXENBUS_GNTTAB_CACHE GnttabCache;
    int WmiReady;
    USHORT Sessions;
    XENIFACE_MUTEX SessionLock;
    LIST_ENTRY SessionHead;
    UNICODE_STRING SuggestedInstanceName;
    UNICODE_STRING InterfaceName;
} XENIFACE_FDO, *PXENIFACE_FDO;
extern PCHAR
FdoGetName(
    IN PXENIFACE_FDO Fdo
    );
extern NTSTATUS
FdoCreate(
    IN PDEVICE_OBJECT PhysicalDeviceObject
    );
extern VOID
FdoDestroy(
    IN PXENIFACE_FDO Fdo
    );
extern VOID
FdoAcquireMutex(
    IN PXENIFACE_FDO Fdo
    );
extern VOID
FdoReleaseMutex(
    IN PXENIFACE_FDO Fdo
    );
extern PDEVICE_OBJECT
FdoGetPhysicalDeviceObject(
    IN PXENIFACE_FDO Fdo
    );
extern VOID
FdoReap(
    IN PXENIFACE_FDO Fdo
    );
extern NTSTATUS
FdoDelegateIrp(
    IN PXENIFACE_FDO Fdo,
    IN PIRP Irp
    );
extern PXENBUS_STORE_INTERFACE
FdoGetStoreInterface(
    IN PXENIFACE_FDO Fdo
    );
extern PXENBUS_SUSPEND_INTERFACE
FdoGetSuspendInterface(
    IN PXENIFACE_FDO Fdo
    );
extern NTSTATUS
FdoDispatch(
    IN PXENIFACE_FDO Fdo,
    IN PIRP Irp
    );
#pragma warning(disable: 4057)
extern PDRIVER_OBJECT
DriverGetDriverObject(
    VOID
    );
extern HANDLE
DriverGetParametersKey(
    VOID
    );
typedef struct _XENIFACE_DX {
    PDEVICE_OBJECT DeviceObject;
    DEVICE_OBJECT_TYPE Type;
    DEVICE_PNP_STATE DevicePnpState;
    DEVICE_PNP_STATE PreviousDevicePnpState;
    SYSTEM_POWER_STATE SystemPowerState;
    DEVICE_POWER_STATE DevicePowerState;
    CHAR Name[200];
    LIST_ENTRY ListEntry;
    struct _XENIFACE_FDO *Fdo;
} XENIFACE_DX, *PXENIFACE_DX;
DEFINE_GUID(GUID_INTERFACE_XENIFACE, 0xb2cfb085, 0xaa5e, 0x47e1, 0x8b, 0xf7, 0x97, 0x93, 0xf3, 0x15, 0x45, 0x65);
typedef enum _XENIFACE_STORE_PERMISSION_MASK {
    XENIFACE_STORE_PERM_NONE = 0,
    XENIFACE_STORE_PERM_READ = 1,
    XENIFACE_STORE_PERM_WRITE = 2,
} XENIFACE_STORE_PERMISSION_MASK;
typedef struct _XENIFACE_STORE_PERMISSION {
    USHORT Domain;
    XENIFACE_STORE_PERMISSION_MASK Mask;
} XENIFACE_STORE_PERMISSION, *PXENIFACE_STORE_PERMISSION;
typedef struct _XENIFACE_STORE_SET_PERMISSIONS_IN {
    PCHAR Path;
    ULONG PathLength;
    ULONG NumberPermissions;
    XENIFACE_STORE_PERMISSION Permissions[ANYSIZE_ARRAY];
} XENIFACE_STORE_SET_PERMISSIONS_IN, *PXENIFACE_STORE_SET_PERMISSIONS_IN;
typedef struct _XENIFACE_STORE_ADD_WATCH_IN {
    PCHAR Path;
    ULONG PathLength;
    HANDLE Event;
} XENIFACE_STORE_ADD_WATCH_IN, *PXENIFACE_STORE_ADD_WATCH_IN;
typedef struct _XENIFACE_STORE_ADD_WATCH_OUT {
    PVOID Context;
} XENIFACE_STORE_ADD_WATCH_OUT, *PXENIFACE_STORE_ADD_WATCH_OUT;
typedef struct _XENIFACE_STORE_REMOVE_WATCH_IN {
    PVOID Context;
} XENIFACE_STORE_REMOVE_WATCH_IN, *PXENIFACE_STORE_REMOVE_WATCH_IN;
typedef struct _XENIFACE_EVTCHN_BIND_INTERDOMAIN_IN {
    USHORT RemoteDomain;
    ULONG RemotePort;
    BOOLEAN Mask;
    HANDLE Event;
} XENIFACE_EVTCHN_BIND_INTERDOMAIN_IN, *PXENIFACE_EVTCHN_BIND_INTERDOMAIN_IN;
typedef struct _XENIFACE_EVTCHN_BIND_INTERDOMAIN_OUT {
    ULONG LocalPort;
} XENIFACE_EVTCHN_BIND_INTERDOMAIN_OUT, *PXENIFACE_EVTCHN_BIND_INTERDOMAIN_OUT;
typedef struct _XENIFACE_EVTCHN_BIND_UNBOUND_IN {
    USHORT RemoteDomain;
    BOOLEAN Mask;
    HANDLE Event;
} XENIFACE_EVTCHN_BIND_UNBOUND_IN, *PXENIFACE_EVTCHN_BIND_UNBOUND_IN;
typedef struct _XENIFACE_EVTCHN_BIND_UNBOUND_OUT {
    ULONG LocalPort;
} XENIFACE_EVTCHN_BIND_UNBOUND_OUT, *PXENIFACE_EVTCHN_BIND_UNBOUND_OUT;
typedef struct _XENIFACE_EVTCHN_CLOSE_IN {
    ULONG LocalPort;
} XENIFACE_EVTCHN_CLOSE_IN, *PXENIFACE_EVTCHN_CLOSE_IN;
typedef struct _XENIFACE_EVTCHN_NOTIFY_IN {
    ULONG LocalPort;
} XENIFACE_EVTCHN_NOTIFY_IN, *PXENIFACE_EVTCHN_NOTIFY_IN;
typedef struct _XENIFACE_EVTCHN_UNMASK_IN {
    ULONG LocalPort;
} XENIFACE_EVTCHN_UNMASK_IN, *PXENIFACE_EVTCHN_UNMASK_IN;
typedef enum _XENIFACE_GNTTAB_PAGE_FLAGS {
    XENIFACE_GNTTAB_READONLY = 1 << 0,
    XENIFACE_GNTTAB_USE_NOTIFY_OFFSET = 1 << 1,
    XENIFACE_GNTTAB_USE_NOTIFY_PORT = 1 << 2,
} XENIFACE_GNTTAB_PAGE_FLAGS;
typedef struct _XENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_IN {
    ULONG RequestId;
    USHORT RemoteDomain;
    ULONG NumberPages;
    XENIFACE_GNTTAB_PAGE_FLAGS Flags;
    ULONG NotifyOffset;
    ULONG NotifyPort;
} XENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_IN, *PXENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_IN;
typedef struct _XENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_OUT {
    PVOID Address;
    ULONG References[ANYSIZE_ARRAY];
} XENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_OUT, *PXENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_OUT;
typedef struct _XENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_IN_V2 {
    USHORT RemoteDomain;
    PVOID Address;
    ULONG NumberPages;
    XENIFACE_GNTTAB_PAGE_FLAGS Flags;
    ULONG NotifyOffset;
    ULONG NotifyPort;
} XENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_IN_V2, *PXENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_IN_V2;
typedef struct _XENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_OUT XENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_OUT_V2, *PXENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_OUT_V2;
typedef struct _XENIFACE_GNTTAB_REVOKE_FOREIGN_ACCESS_IN {
    ULONG RequestId;
} XENIFACE_GNTTAB_REVOKE_FOREIGN_ACCESS_IN, *PXENIFACE_GNTTAB_REVOKE_FOREIGN_ACCESS_IN;
typedef struct _XENIFACE_GNTTAB_REVOKE_FOREIGN_ACCESS_IN_V2 {
    PVOID Address;
} XENIFACE_GNTTAB_REVOKE_FOREIGN_ACCESS_IN_V2, * PXENIFACE_GNTTAB_REVOKE_FOREIGN_ACCESS_IN_V2;
typedef struct _XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN {
    ULONG RequestId;
    USHORT RemoteDomain;
    ULONG NumberPages;
    XENIFACE_GNTTAB_PAGE_FLAGS Flags;
    ULONG NotifyOffset;
    ULONG NotifyPort;
    ULONG References[ANYSIZE_ARRAY];
} XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN, *PXENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN;
typedef struct _XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT {
    PVOID Address;
} XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT, *PXENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT;
typedef struct _XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN_V2 {
    USHORT RemoteDomain;
    ULONG NumberPages;
    XENIFACE_GNTTAB_PAGE_FLAGS Flags;
    ULONG NotifyOffset;
    ULONG NotifyPort;
    ULONG References[ANYSIZE_ARRAY];
} XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN_V2, *PXENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN_V2;
typedef struct _XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT_V2, *PXENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT_V2;
typedef struct _XENIFACE_GNTTAB_UNMAP_FOREIGN_PAGES_IN {
    ULONG RequestId;
} XENIFACE_GNTTAB_UNMAP_FOREIGN_PAGES_IN, *PXENIFACE_GNTTAB_UNMAP_FOREIGN_PAGES_IN;
typedef struct _XENIFACE_GNTTAB_UNMAP_FOREIGN_PAGES_IN_V2 {
    PVOID Address;
} XENIFACE_GNTTAB_UNMAP_FOREIGN_PAGES_IN_V2, *PXENIFACE_GNTTAB_UNMAP_FOREIGN_PAGES_IN_V2;
typedef struct _XENIFACE_SUSPEND_REGISTER_IN {
    HANDLE Event;
} XENIFACE_SUSPEND_REGISTER_IN, *PXENIFACE_SUSPEND_REGISTER_IN;
typedef struct _XENIFACE_SUSPEND_REGISTER_OUT {
    PVOID Context;
} XENIFACE_SUSPEND_REGISTER_OUT, *PXENIFACE_SUSPEND_REGISTER_OUT;
typedef struct _XENIFACE_SHAREDINFO_GET_TIME_OUT {
    FILETIME Time;
    BOOLEAN Local;
} XENIFACE_SHAREDINFO_GET_TIME_OUT, *PXENIFACE_SHAREDINFO_GET_TIME_OUT;
typedef struct _XENIFACE_STORE_CONTEXT {
    LIST_ENTRY Entry;
    PCHAR Path;
    PXENIFACE_THREAD Thread;
    PXENBUS_STORE_WATCH Watch;
    PKEVENT Event;
    PVOID FileObject;
} XENIFACE_STORE_CONTEXT, *PXENIFACE_STORE_CONTEXT;
typedef struct _XENIFACE_EVTCHN_CONTEXT {
    LIST_ENTRY Entry;
    PXENBUS_EVTCHN_CHANNEL Channel;
    ULONG LocalPort;
    PKEVENT Event;
    PXENIFACE_FDO Fdo;
    KDPC Dpc;
    PVOID FileObject;
} XENIFACE_EVTCHN_CONTEXT, *PXENIFACE_EVTCHN_CONTEXT;
typedef struct _XENIFACE_SUSPEND_CONTEXT {
    LIST_ENTRY Entry;
    PKEVENT Event;
    PVOID FileObject;
} XENIFACE_SUSPEND_CONTEXT, *PXENIFACE_SUSPEND_CONTEXT;
typedef enum _XENIFACE_GNTTAB_CONTEXT_TYPE {
    XENIFACE_GNTTAB_CONTEXT_GRANT = 1,
    XENIFACE_GNTTAB_CONTEXT_MAP
} XENIFACE_GNTTAB_CONTEXT_TYPE;
#pragma warning(push)
#pragma warning(disable:4201)
typedef struct _XENIFACE_GNTTAB_CONTEXT {
    LIST_ENTRY Entry;
    XENIFACE_GNTTAB_CONTEXT_TYPE Type;
    BOOLEAN UseRequestId;
    ULONG RequestId;
    PEPROCESS Process;
    USHORT RemoteDomain;
    ULONG NumberPages;
    XENIFACE_GNTTAB_PAGE_FLAGS Flags;
    ULONG NotifyOffset;
    ULONG NotifyPort;
    union {
        PXENBUS_GNTTAB_ENTRY *Grants;
        PHYSICAL_ADDRESS Address;
    };
    PVOID KernelVa;
    PVOID UserVa;
    PMDL Mdl;
} XENIFACE_GNTTAB_CONTEXT, *PXENIFACE_GNTTAB_CONTEXT;
#pragma warning(pop)
NTSTATUS
__CaptureUserBuffer(
    __in PVOID Buffer,
    __in ULONG Length,
    __out PVOID *CapturedBuffer
    );
VOID
__FreeCapturedBuffer(
    __in_opt PVOID CapturedBuffer
    );
NTSTATUS
XenIfaceIoctl(
    __in PXENIFACE_FDO Fdo,
    __inout PIRP Irp
    );
_IRQL_requires_(PASSIVE_LEVEL)
VOID
XenIfaceCleanup(
    __in PXENIFACE_FDO Fdo,
    __in_opt PFILE_OBJECT FileObject
    );
DECLSPEC_NOINLINE
NTSTATUS
IoctlStoreRead(
    __in PXENIFACE_FDO Fdo,
    __in PCHAR Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __out PULONG_PTR Info
    );
DECLSPEC_NOINLINE
NTSTATUS
IoctlStoreWrite(
    __in PXENIFACE_FDO Fdo,
    __in PCHAR Buffer,
    __in ULONG InLen,
    __in ULONG OutLen
    );
DECLSPEC_NOINLINE
NTSTATUS
IoctlStoreDirectory(
    __in PXENIFACE_FDO Fdo,
    __in PCHAR Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __out PULONG_PTR Info
    );
DECLSPEC_NOINLINE
NTSTATUS
IoctlStoreRemove(
    __in PXENIFACE_FDO Fdo,
    __in PCHAR Buffer,
    __in ULONG InLen,
    __in ULONG OutLen
    );
DECLSPEC_NOINLINE
NTSTATUS
IoctlStoreSetPermissions(
    __in PXENIFACE_FDO Fdo,
    __in PVOID Buffer,
    __in ULONG InLen,
    __in ULONG OutLen
    );
DECLSPEC_NOINLINE
NTSTATUS
IoctlStoreAddWatch(
    __in PXENIFACE_FDO Fdo,
    __in PVOID Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __in PFILE_OBJECT FileObject,
    __out PULONG_PTR Info
    );
DECLSPEC_NOINLINE
NTSTATUS
IoctlStoreRemoveWatch(
    __in PXENIFACE_FDO Fdo,
    __in PVOID Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __in PFILE_OBJECT FileObject
    );
_IRQL_requires_max_(DISPATCH_LEVEL)
VOID
StoreFreeWatch(
    __in PXENIFACE_FDO Fdo,
    __inout PXENIFACE_STORE_CONTEXT Context
    );
DECLSPEC_NOINLINE
NTSTATUS
IoctlEvtchnBindUnbound(
    __in PXENIFACE_FDO Fdo,
    __in PVOID Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __in PFILE_OBJECT FileObject,
    __out PULONG_PTR Info
    );
DECLSPEC_NOINLINE
NTSTATUS
IoctlEvtchnBindInterdomain(
    __in PXENIFACE_FDO Fdo,
    __in PVOID Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __in PFILE_OBJECT FileObject,
    __out PULONG_PTR Info
    );
DECLSPEC_NOINLINE
NTSTATUS
IoctlEvtchnClose(
    __in PXENIFACE_FDO Fdo,
    __in PVOID Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __in PFILE_OBJECT FileObject
    );
DECLSPEC_NOINLINE
NTSTATUS
IoctlEvtchnNotify(
    __in PXENIFACE_FDO Fdo,
    __in PVOID Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __in PFILE_OBJECT FileObject
    );
DECLSPEC_NOINLINE
NTSTATUS
IoctlEvtchnUnmask(
    __in PXENIFACE_FDO Fdo,
    __in PVOID Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __in PFILE_OBJECT FileObject
    );
_Requires_lock_not_held_(Fdo->EvtchnLock)
DECLSPEC_NOINLINE
NTSTATUS
EvtchnNotify(
    __in PXENIFACE_FDO Fdo,
    __in ULONG LocalPort,
    __in_opt PFILE_OBJECT FileObject
    );
_Function_class_(KDEFERRED_ROUTINE)
_IRQL_requires_(DISPATCH_LEVEL)
_IRQL_requires_same_
VOID
EvtchnNotificationDpc(
    __in PKDPC Dpc,
    __in_opt PVOID Context,
    __in_opt PVOID Argument1,
    __in_opt PVOID Argument2
    );
_IRQL_requires_(PASSIVE_LEVEL)
VOID
EvtchnFree(
    __in PXENIFACE_FDO Fdo,
    __inout PXENIFACE_EVTCHN_CONTEXT Context
    );
DECLSPEC_NOINLINE
NTSTATUS
IoctlGnttabPermitForeignAccess(
    __in PXENIFACE_FDO Fdo,
    __in PVOID Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __inout PIRP Irp
    );
DECLSPEC_NOINLINE
NTSTATUS
IoctlGnttabRevokeForeignAccess(
    __in PXENIFACE_FDO Fdo,
    __in PVOID Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __in ULONG ControlCode
    );
DECLSPEC_NOINLINE
NTSTATUS
IoctlGnttabMapForeignPages(
    __in PXENIFACE_FDO Fdo,
    __in PVOID Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __inout PIRP Irp
    );
DECLSPEC_NOINLINE
NTSTATUS
IoctlGnttabUnmapForeignPages(
    __in PXENIFACE_FDO Fdo,
    __in PVOID Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __in ULONG ControlCode
    );
_Acquires_exclusive_lock_(((PXENIFACE_FDO)Argument)->GnttabCacheLock)
_IRQL_requires_(DISPATCH_LEVEL)
VOID
GnttabAcquireLock(
    __in PVOID Argument
    );
_Releases_exclusive_lock_(((PXENIFACE_FDO)Argument)->GnttabCacheLock)
_IRQL_requires_(DISPATCH_LEVEL)
VOID
GnttabReleaseLock(
    __in PVOID Argument
    );
_Function_class_(IO_WORKITEM_ROUTINE)
VOID
CompleteGnttabIrp(
    __in PDEVICE_OBJECT DeviceObject,
    __in_opt PVOID Context
    );
_IRQL_requires_max_(APC_LEVEL)
VOID
GnttabFreeGrant(
    __in PXENIFACE_FDO Fdo,
    __inout PXENIFACE_GNTTAB_CONTEXT Context
    );
_IRQL_requires_max_(APC_LEVEL)
VOID
GnttabFreeMap(
    __in PXENIFACE_FDO Fdo,
    __inout PXENIFACE_GNTTAB_CONTEXT Context
    );
NTSTATUS
IoctlSuspendGetCount(
    __in PXENIFACE_FDO Fdo,
    __in PCHAR Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __out PULONG_PTR Info
    );
NTSTATUS
IoctlSuspendRegister(
    __in PXENIFACE_FDO Fdo,
    __in PVOID Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __in PFILE_OBJECT FileObject,
    __out PULONG_PTR Info
    );
NTSTATUS
IoctlSuspendDeregister(
    __in PXENIFACE_FDO Fdo,
    __in PVOID Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __in PFILE_OBJECT FileObject
    );
VOID
SuspendEventFire(
    __in PXENIFACE_FDO Fdo
    );
_IRQL_requires_max_(DISPATCH_LEVEL)
VOID
SuspendFreeEvent(
    __in PXENIFACE_FDO Fdo,
    __inout PXENIFACE_SUSPEND_CONTEXT Context
    );
NTSTATUS
IoctlSharedInfoGetTime(
    __in PXENIFACE_FDO Fdo,
    __in PCHAR Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __out PULONG_PTR Info
    );
NTSTATUS
IoctlLog(
    __in PXENIFACE_FDO Fdo,
    __in PCHAR Buffer,
    __in ULONG InLen,
    __in ULONG OutLen
    );
NTSTATUS
CsqInsertIrpEx(
    _In_ PIO_CSQ Csq,
    _In_ PIRP Irp,
    _In_ PVOID InsertContext
    );
VOID
CsqRemoveIrp(
    _In_ PIO_CSQ Csq,
    _In_ PIRP Irp
    );
PIRP
CsqPeekNextIrp(
    _In_ PIO_CSQ Csq,
    _In_opt_ PIRP Irp,
    _In_opt_ PVOID PeekContext
    );
_IRQL_raises_(DISPATCH_LEVEL)
_IRQL_requires_max_(DISPATCH_LEVEL)
_Acquires_lock_(CONTAINING_RECORD(Csq, XENIFACE_FDO, IrpQueue)->IrpQueueLock)
VOID
CsqAcquireLock(
    _In_ PIO_CSQ Csq,
    _Out_ _At_(*Irql, _Post_ _IRQL_saves_) PKIRQL Irql
    );
_IRQL_requires_(DISPATCH_LEVEL)
_Releases_lock_(CONTAINING_RECORD(Csq, XENIFACE_FDO, IrpQueue)->IrpQueueLock)
VOID
CsqReleaseLock(
    _In_ PIO_CSQ Csq,
    _In_ _IRQL_restores_ KIRQL Irql
    );
_IRQL_requires_max_(DISPATCH_LEVEL)
VOID
CsqCompleteCanceledIrp(
    _In_ PIO_CSQ Csq,
    _In_ PIRP Irp
    );
static FORCEINLINE LONG
__ffs(
    IN unsigned long long mask
    )
{
    unsigned char *array = (unsigned char *)&mask;
    unsigned int byte;
    unsigned int bit;
    unsigned char val;
    val = 0;
    byte = 0;
    while (byte < 8) {
        val = array[byte];
        if (val != 0)
            break;
        byte++;
    }
    if (byte == 8)
        return -1;
    bit = 0;
    while (bit < 8) {
        if (val & 0x01)
            break;
        val >>= 1;
        bit++;
    }
    return (byte * 8) + bit;
}
static FORCEINLINE VOID
__CpuId(
    IN ULONG Leaf,
    OUT PULONG EAX OPTIONAL,
    OUT PULONG EBX OPTIONAL,
    OUT PULONG ECX OPTIONAL,
    OUT PULONG EDX OPTIONAL
    )
{
    int Value[4] = {0};
    __cpuid(Value, Leaf);
    if (EAX)
        *EAX = (ULONG)Value[0];
    if (EBX)
        *EBX = (ULONG)Value[1];
    if (ECX)
        *ECX = (ULONG)Value[2];
    if (EDX)
        *EDX = (ULONG)Value[3];
}
static FORCEINLINE LONG
__InterlockedAdd(
    IN LONG *Value,
    IN LONG Delta
    )
{
    LONG New;
    LONG Old;
    do {
        Old = *Value;
        New = Old + Delta;
    } while (InterlockedCompareExchange(Value, New, Old) != Old);
    return New;
}
static FORCEINLINE LONG
__InterlockedSubtract(
    IN LONG *Value,
    IN LONG Delta
    )
{
    LONG New;
    LONG Old;
    do {
        Old = *Value;
        New = Old - Delta;
    } while (InterlockedCompareExchange(Value, New, Old) != Old);
    return New;
}
__checkReturn
static FORCEINLINE PVOID
__AllocatePoolWithTag(
    IN POOL_TYPE PoolType,
    IN SIZE_T NumberOfBytes,
    IN ULONG Tag
    )
{
    PUCHAR Buffer;
    ;
    if (NumberOfBytes == 0)
        return NULL;
#pragma warning(suppress:28160)
    Buffer = ExAllocatePoolWithTag(PoolType, NumberOfBytes, Tag);
    if (Buffer == NULL)
        return NULL;
    RtlZeroMemory(Buffer, NumberOfBytes);
    return Buffer;
}
static FORCEINLINE VOID
__FreePoolWithTag(
    IN PVOID Buffer,
    IN ULONG Tag
    )
{
    ExFreePoolWithTag(Buffer, Tag);
}
static FORCEINLINE PMDL
__AllocatePages(
    IN ULONG Count
    )
{
    PHYSICAL_ADDRESS LowAddress;
    PHYSICAL_ADDRESS HighAddress;
    LARGE_INTEGER SkipBytes;
    SIZE_T TotalBytes;
    PMDL Mdl;
    PUCHAR MdlMappedSystemVa;
    NTSTATUS status;
    LowAddress.QuadPart = 0ull;
    HighAddress.QuadPart = ~0ull;
    SkipBytes.QuadPart = 0ull;
    TotalBytes = (SIZE_T)PAGE_SIZE * Count;
    Mdl = MmAllocatePagesForMdlEx(LowAddress,
                                  HighAddress,
                                  SkipBytes,
                                  TotalBytes,
                                  MmCached,
                                  MM_ALLOCATE_FULLY_REQUIRED);
    status = STATUS_NO_MEMORY;
    if (Mdl == NULL)
        goto fail1;
    if (Mdl->ByteCount < TotalBytes)
        goto fail2;
    do { ((!((Mdl->MdlFlags & (MDL_MAPPED_TO_SYSTEM_VA | MDL_PARTIAL_HAS_BEEN_MAPPED | MDL_PARTIAL | MDL_PARENT_MAPPED_SYSTEM_VA | MDL_SOURCE_IS_NONPAGED_POOL | MDL_IO_SPACE)) == 0)) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "(Mdl->MdlFlags & (MDL_MAPPED_TO_SYSTEM_VA | MDL_PARTIAL_HAS_BEEN_MAPPED | MDL_PARTIAL | MDL_PARENT_MAPPED_SYSTEM_VA | MDL_SOURCE_IS_NONPAGED_POOL | MDL_IO_SPACE)) == 0" "\n"), , 0, 0) : 1); ; } while (0);
    MdlMappedSystemVa = MmMapLockedPagesSpecifyCache(Mdl,
                                                     KernelMode,
                                                     MmCached,
                                                     NULL,
                                                     0,
                                                     NormalPagePriority);
    status = STATUS_UNSUCCESSFUL;
    if (MdlMappedSystemVa == NULL)
        goto fail3;
    Mdl->StartVa = PAGE_ALIGN(MdlMappedSystemVa);
    do { ULONGLONG _Lval = (ULONGLONG)(Mdl->ByteOffset); ULONGLONG _Rval = (ULONGLONG)(0); if (!(_Lval == _Rval)) { __Error("PROJECT" "|" __FUNCTION__ ": ", "%s = %llu\n", "Mdl->ByteOffset", _Lval); __Error("PROJECT" "|" __FUNCTION__ ": ", "%s = %llu\n", "0", _Rval); do { ((!((Mdl->ByteOffset) == (0))) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "(Mdl->ByteOffset) == (0)" "\n"), , 0, 0) : 1); ; } while (0); } } while (0);
    do { PVOID _Lval = (PVOID)(Mdl->StartVa); PVOID _Rval = (PVOID)(MdlMappedSystemVa); if (!(_Lval == _Rval)) { __Error("PROJECT" "|" __FUNCTION__ ": ", "%s = %p\n", "Mdl->StartVa", _Lval); __Error("PROJECT" "|" __FUNCTION__ ": ", "%s = %p\n", "MdlMappedSystemVa", _Rval); do { ((!((Mdl->StartVa) == (MdlMappedSystemVa))) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "(Mdl->StartVa) == (MdlMappedSystemVa)" "\n"), , 0, 0) : 1); ; } while (0); } } while (0);
    do { PVOID _Lval = (PVOID)(Mdl->MappedSystemVa); PVOID _Rval = (PVOID)(MdlMappedSystemVa); if (!(_Lval == _Rval)) { __Error("PROJECT" "|" __FUNCTION__ ": ", "%s = %p\n", "Mdl->MappedSystemVa", _Lval); __Error("PROJECT" "|" __FUNCTION__ ": ", "%s = %p\n", "MdlMappedSystemVa", _Rval); do { ((!((Mdl->MappedSystemVa) == (MdlMappedSystemVa))) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "(Mdl->MappedSystemVa) == (MdlMappedSystemVa)" "\n"), , 0, 0) : 1); ; } while (0); } } while (0);
    return Mdl;
fail3:
fail2:
    MmFreePagesFromMdl(Mdl);
    ExFreePool(Mdl);
fail1:
    return NULL;
}
static FORCEINLINE VOID
__FreePages(
    IN PMDL Mdl
    )
{
    PUCHAR MdlMappedSystemVa;
    do { ((!(Mdl->MdlFlags & MDL_MAPPED_TO_SYSTEM_VA)) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "Mdl->MdlFlags & MDL_MAPPED_TO_SYSTEM_VA" "\n"), , 0, 0) : 1); ; } while (0);
    MdlMappedSystemVa = Mdl->MappedSystemVa;
    MmUnmapLockedPages(MdlMappedSystemVa, Mdl);
    MmFreePagesFromMdl(Mdl);
    ExFreePool(Mdl);
}
static FORCEINLINE PCHAR
__strtok_r(
    IN PCHAR Buffer,
    IN PCHAR Delimiter,
    IN OUT PCHAR *Context
    )
{
    PCHAR Token;
    PCHAR End;
    if (Buffer != NULL)
        *Context = Buffer;
    Token = *Context;
    if (Token == NULL)
        return NULL;
    while (*Token != '\0' &&
           strchr(Delimiter, *Token) != NULL)
        Token++;
    if (*Token == '\0')
        return NULL;
    End = Token + 1;
    while (*End != '\0' &&
           strchr(Delimiter, *End) == NULL)
        End++;
    if (*End != '\0')
        *End++ = '\0';
    *Context = End;
    return Token;
}
static FORCEINLINE PWCHAR
__wcstok_r(
    IN PWCHAR Buffer,
    IN PWCHAR Delimiter,
    IN OUT PWCHAR *Context
    )
{
    PWCHAR Token;
    PWCHAR End;
    if (Buffer != NULL)
        *Context = Buffer;
    Token = *Context;
    if (Token == NULL)
        return NULL;
    while (*Token != L'\0' &&
           wcschr(Delimiter, *Token) != NULL)
        Token++;
    if (*Token == L'\0')
        return NULL;
    End = Token + 1;
    while (*End != L'\0' &&
           wcschr(Delimiter, *End) == NULL)
        End++;
    if (*End != L'\0')
        *End++ = L'\0';
    *Context = End;
    return Token;
}
static FORCEINLINE CHAR
__toupper(
    IN CHAR Character
    )
{
    if (Character < 'a' || Character > 'z')
        return Character;
    return 'A' + Character - 'a';
}
static FORCEINLINE CHAR
__tolower(
    IN CHAR Character
    )
{
    if (Character < 'A' || Character > 'Z')
        return Character;
    return 'a' + Character - 'A';
}
_Function_class_(IO_WORKITEM_ROUTINE)
VOID
CompleteGnttabIrp(
    __in PDEVICE_OBJECT DeviceObject,
    __in_opt PVOID Context
    )
{
    PXENIFACE_DX Dx = (PXENIFACE_DX)DeviceObject->DeviceExtension;
    PXENIFACE_FDO Fdo = Dx->Fdo;
    PIRP Irp = Context;
    PXENIFACE_GNTTAB_CONTEXT GnttabContext;
    PIO_WORKITEM WorkItem;
    KAPC_STATE ApcState;
    BOOLEAN ChangeProcess;
    do { ((!(Context != NULL)) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "Context != NULL" "\n"), , 0, 0) : 1); ; } while (0);
    GnttabContext = Irp->Tail.Overlay.DriverContext[0];
    WorkItem = Irp->Tail.Overlay.DriverContext[1];
    ChangeProcess = PsGetCurrentProcess() != GnttabContext->Process;
    if (ChangeProcess) {
        __Trace("PROJECT" "|" __FUNCTION__ ": ", "Changing process from %p to %p\n", PsGetCurrentProcess(), GnttabContext->Process);
        KeStackAttachProcess(GnttabContext->Process, &ApcState);
    }
    __Trace("PROJECT" "|" __FUNCTION__ ": ", "Irp %p, Process %p, Id %lu, Type %d, IRQL %d\n", Irp, GnttabContext->Process, GnttabContext->RequestId, GnttabContext->Type, KeGetCurrentIrql());
    switch (GnttabContext->Type) {
    case XENIFACE_GNTTAB_CONTEXT_GRANT:
        GnttabFreeGrant(Fdo, GnttabContext);
        break;
    case XENIFACE_GNTTAB_CONTEXT_MAP:
        GnttabFreeMap(Fdo, GnttabContext);
        break;
    default:
        do { ((!(0)) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "0" "\n"), , 0, 0) : 1); ; } while (0);
    }
    if (ChangeProcess)
        KeUnstackDetachProcess(&ApcState);
    IoFreeWorkItem(WorkItem);
    Irp->IoStatus.Status = STATUS_CANCELLED;
    Irp->IoStatus.Information = 0;
    IoCompleteRequest(Irp, IO_NO_INCREMENT);
}
_Acquires_exclusive_lock_(((PXENIFACE_FDO)Argument)->GnttabCacheLock)
_IRQL_requires_(DISPATCH_LEVEL)
VOID
GnttabAcquireLock(
    __in PVOID Argument
    )
{
    PXENIFACE_FDO Fdo = Argument;
    do { ((!(KeGetCurrentIrql() == DISPATCH_LEVEL)) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "KeGetCurrentIrql() == DISPATCH_LEVEL" "\n"), , 0, 0) : 1); ; } while (0);
    KeAcquireSpinLockAtDpcLevel(&Fdo->GnttabCacheLock);
}
_Releases_exclusive_lock_(((PXENIFACE_FDO)Argument)->GnttabCacheLock)
_IRQL_requires_(DISPATCH_LEVEL)
VOID
GnttabReleaseLock(
    __in PVOID Argument
    )
{
    PXENIFACE_FDO Fdo = Argument;
    do { ((!(KeGetCurrentIrql() == DISPATCH_LEVEL)) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "KeGetCurrentIrql() == DISPATCH_LEVEL" "\n"), , 0, 0) : 1); ; } while (0);
    KeReleaseSpinLockFromDpcLevel(&Fdo->GnttabCacheLock);
}
_Requires_lock_not_held_(Fdo->IrpQueueLock)
static
PIRP
FindGnttabIrp(
    __in PXENIFACE_FDO Fdo,
    __in PXENIFACE_GNTTAB_CONTEXT Context
    )
{
    KIRQL Irql;
    PIRP Irp;
    CsqAcquireLock(&Fdo->IrpQueue, &Irql);
    Irp = CsqPeekNextIrp(&Fdo->IrpQueue, NULL, Context);
    CsqReleaseLock(&Fdo->IrpQueue, Irql);
    return Irp;
}
static
void
GnttabStopSharing(
    __in PXENIFACE_FDO Fdo,
    __inout PXENIFACE_GNTTAB_CONTEXT Context,
    __in ULONG NumberPages
)
{
    if (Context->Grants != NULL) {
        for (ULONG Page = 0; Page < NumberPages; Page++) {
            do { ((!((((NTSTATUS)((&Fdo->GnttabInterface)->GnttabRevokeForeignAccess((PINTERFACE)(&Fdo->GnttabInterface), Fdo->GnttabCache, 0, Context->Grants[Page]))) >= 0))) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "(((NTSTATUS)((&Fdo->GnttabInterface)->GnttabRevokeForeignAccess((PINTERFACE)(&Fdo->GnttabInterface), Fdo->GnttabCache, 0, Context->Grants[Page]))) >= 0)" "\n"), , 0, 0) : 1); ; } while (0);
        }
        RtlZeroMemory(Context->Grants, Context->NumberPages * sizeof(Context->Grants[0]));
        __FreePoolWithTag(Context->Grants, (ULONG) 'XIfc');
        Context->Grants = NULL;
    }
    if (Context->Mdl != NULL) {
        if (Context->KernelVa != NULL) {
            MmUnmapLockedPages(Context->UserVa, Context->Mdl);
        } else {
            try {
                MmUnlockPages(Context->Mdl);
            } except(EXCEPTION_EXECUTE_HANDLER) {
                __Error("PROJECT" "|" __FUNCTION__ ": ", "Failed to unlock user pages: 0x%x\n", GetExceptionCode());
            }
        }
        IoFreeMdl(Context->Mdl);
        Context->Mdl = NULL;
    }
    if (Context->KernelVa != NULL) {
        __FreePoolWithTag(Context->KernelVa, (ULONG) 'XIfc');
        Context->KernelVa = NULL;
    }
}
static
NTSTATUS
GnttabPermitForeignAccess(
    __in PXENIFACE_FDO Fdo,
    __inout PXENIFACE_GNTTAB_CONTEXT Context
    )
{
    NTSTATUS Status;
    ULONG Page = 0;
    size_t GrantsSize = 0;
    ULONG SharedSize = 0;
    __Trace("PROJECT" "|" __FUNCTION__ ": ", "> RemoteDomain %d, UserVa %p, NumberPages %lu, Flags 0x%x, Offset 0x%x, Port %d, Process %p, Id %lu\n", Context->RemoteDomain, Context->UserVa, Context->NumberPages, Context->Flags, Context->NotifyOffset, Context->NotifyPort, Context->Process, Context->RequestId);
    Status = STATUS_INVALID_PARAMETER;
    if (FindGnttabIrp(Fdo, Context) != NULL)
        goto fail1;
    GrantsSize = Context->NumberPages * sizeof(PXENBUS_GNTTAB_ENTRY);
    SharedSize = Context->NumberPages * PAGE_SIZE;
    Status = STATUS_NO_MEMORY;
    Context->Grants = __AllocatePoolWithTag(NonPagedPool, GrantsSize, (ULONG) 'XIfc');
    if (Context->Grants == NULL)
        goto fail2;
    if (Context->UserVa == NULL) {
        Status = STATUS_NO_MEMORY;
        Context->KernelVa = __AllocatePoolWithTag(NonPagedPool, SharedSize, (ULONG) 'XIfc');
        if (Context->KernelVa == NULL)
            goto fail3;
        Context->Mdl = IoAllocateMdl(Context->KernelVa, SharedSize, 0, 0, NULL);
        if (Context->Mdl == NULL)
            goto fail4;
        MmBuildMdlForNonPagedPool(Context->Mdl);
        do { ((!(MmGetMdlByteCount(Context->Mdl) == SharedSize)) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "MmGetMdlByteCount(Context->Mdl) == SharedSize" "\n"), , 0, 0) : 1); ; } while (0);
    } else {
        Context->KernelVa = NULL;
        Context->Mdl = IoAllocateMdl(Context->UserVa, SharedSize, 0, 0, NULL);
        if (Context->Mdl == NULL)
            goto fail4;
        try {
            MmProbeAndLockPages(Context->Mdl,
                                UserMode,
                                (Context->Flags & XENIFACE_GNTTAB_READONLY) != 0 ? IoReadAccess : IoWriteAccess);
        } except(EXCEPTION_EXECUTE_HANDLER) {
            Status = GetExceptionCode();
            __Error("PROJECT" "|" __FUNCTION__ ": ", "Failed to lock user pages: 0x%x\n", Status);
            Page = 0;
            goto fail5;
        }
    }
    for (Page = 0; Page < Context->NumberPages; Page++) {
        Status = (&Fdo->GnttabInterface)->GnttabPermitForeignAccess((PINTERFACE)(&Fdo->GnttabInterface), Fdo->GnttabCache, 0, Context->RemoteDomain, MmGetMdlPfnArray(Context->Mdl)[Page], (Context->Flags & XENIFACE_GNTTAB_READONLY) != 0, &(Context->Grants[Page]));
        __Info("PROJECT" "|" __FUNCTION__ ": ", "Grants[%lu] = %p\n", Page, Context->Grants[Page]);
        if (!(((NTSTATUS)(Status)) >= 0))
            goto fail5;
    }
    if (Context->KernelVa != NULL) {
#pragma prefast(suppress:6320)
        try {
            Context->UserVa = MmMapLockedPagesSpecifyCache(Context->Mdl,
                                                           UserMode,
                                                           MmCached,
                                                           NULL,
                                                           0,
                                                           NormalPagePriority);
        } except (EXCEPTION_EXECUTE_HANDLER) {
            Status = GetExceptionCode();
            goto fail6;
        }
    }
    __Trace("PROJECT" "|" __FUNCTION__ ": ", "< Context %p, KernelVa %p, UserVa %p\n", Context, Context->KernelVa, Context->UserVa);
    return STATUS_SUCCESS;
fail6:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail6\n");
fail5:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail5\n");
fail4:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail4\n");
fail3:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail3\n");
fail2:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail2\n");
fail1:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail1\n");
    GnttabStopSharing(Fdo, Context, Page);
    return Status;
}
DECLSPEC_NOINLINE
NTSTATUS
IoctlGnttabPermitForeignAccess(
    __in PXENIFACE_FDO Fdo,
    __in PVOID Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __inout PIRP Irp
    )
{
    NTSTATUS Status;
    PXENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_IN In1 = NULL;
    PXENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_IN_V2 In = NULL;
    PXENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_OUT Out = Irp->UserBuffer;
    PXENIFACE_GNTTAB_CONTEXT Context;
    ULONG Page;
    ULONG ControlCode = IoGetCurrentIrpStackLocation(Irp)->Parameters.DeviceIoControl.IoControlCode;
    Status = STATUS_INVALID_BUFFER_SIZE;
    if ((InLen != sizeof(XENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_IN) && ControlCode == CTL_CODE(FILE_DEVICE_UNKNOWN, 0x820, METHOD_NEITHER, FILE_ANY_ACCESS))
        || (InLen != sizeof(XENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_IN_V2) && ControlCode == CTL_CODE(FILE_DEVICE_UNKNOWN, 0x824, METHOD_NEITHER, FILE_ANY_ACCESS)))
        goto fail1;
    if (ControlCode == CTL_CODE(FILE_DEVICE_UNKNOWN, 0x820, METHOD_NEITHER, FILE_ANY_ACCESS)) {
        Status = __CaptureUserBuffer(Buffer, InLen, &In1);
        if (!(((NTSTATUS)(Status)) >= 0))
            goto fail2;
        Status = STATUS_NO_MEMORY;
        In = __AllocatePoolWithTag(NonPagedPool, sizeof(*In), (ULONG) 'XIfc');
        if (!In)
            goto fail3;
        In->RemoteDomain = In1->RemoteDomain;
        In->Address = NULL;
        In->NumberPages = In->NumberPages;
        In->Flags = In1->Flags;
        In->NotifyOffset = In1->NotifyOffset;
        In->NotifyPort = In1->NotifyPort;
    } else {
        Status = __CaptureUserBuffer(Buffer, InLen, &In);
        if (!(((NTSTATUS)(Status)) >= 0))
            goto fail2;
    }
    Status = STATUS_INVALID_PARAMETER;
    if (In->NumberPages == 0 || In->NumberPages > 1024 * 1024) {
        goto fail4;
    }
    if ((In->Flags & XENIFACE_GNTTAB_USE_NOTIFY_OFFSET) &&
        (In->NotifyOffset >= In->NumberPages * PAGE_SIZE)) {
        goto fail5;
    }
    Status = STATUS_INVALID_BUFFER_SIZE;
    if (OutLen != (ULONG)FIELD_OFFSET(XENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_OUT, References[In->NumberPages]))
        goto fail6;
    Status = STATUS_NO_MEMORY;
    Context = __AllocatePoolWithTag(NonPagedPool, sizeof(XENIFACE_GNTTAB_CONTEXT), (ULONG) 'XIfc');
    if (Context == NULL)
        goto fail7;
    Context->Type = XENIFACE_GNTTAB_CONTEXT_GRANT;
    Context->Process = PsGetCurrentProcess();
    Context->RemoteDomain = In->RemoteDomain;
    Context->UserVa = In->Address;
    Context->NumberPages = In->NumberPages;
    Context->Flags = In->Flags;
    Context->NotifyOffset = In->NotifyOffset;
    Context->NotifyPort = In->NotifyPort;
    __FreeCapturedBuffer(In);
    In = NULL;
    if (ControlCode == CTL_CODE(FILE_DEVICE_UNKNOWN, 0x820, METHOD_NEITHER, FILE_ANY_ACCESS)) {
        do { PVOID _Lval = (PVOID)(In1); PVOID _Rval = (PVOID)(NULL); if (!(_Lval != _Rval)) { __Error("PROJECT" "|" __FUNCTION__ ": ", "%s = %p\n", "In1", _Lval); __Error("PROJECT" "|" __FUNCTION__ ": ", "%s = %p\n", "NULL", _Rval); do { ((!((In1) != (NULL))) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "(In1) != (NULL)" "\n"), , 0, 0) : 1); ; } while (0); } } while (0);
        Context->UseRequestId = 1;
        Context->RequestId = In1->RequestId;
        __FreeCapturedBuffer(In1);
        In1 = NULL;
    } else {
        Context->UseRequestId = 0;
        Context->RequestId = 0;
    }
    Status = GnttabPermitForeignAccess(Fdo, Context);
    if (!(((NTSTATUS)(Status)) >= 0))
        goto fail8;
    __Trace("PROJECT" "|" __FUNCTION__ ": ", "< Context %p, Irp %p, KernelVa %p, UserVa %p\n", Context, Irp, Context->KernelVa, Context->UserVa);
#pragma prefast(suppress: 6320)
    try {
        ProbeForWrite(Out, OutLen, 1);
        Out->Address = Context->UserVa;
        for (Page = 0; Page < Context->NumberPages; Page++) {
            Out->References[Page] = (&Fdo->GnttabInterface)->GnttabGetReference((PINTERFACE)(&Fdo->GnttabInterface), Context->Grants[Page]);
        }
    } except(EXCEPTION_EXECUTE_HANDLER) {
        Status = GetExceptionCode();
        __Error("PROJECT" "|" __FUNCTION__ ": ", "Exception 0x%lx while probing/writing output buffer at %p, size 0x%lx\n", Status, Out, OutLen);
        goto fail9;
    }
    Irp->Tail.Overlay.DriverContext[0] = Context;
    Status = IoCsqInsertIrpEx(&Fdo->IrpQueue, Irp, NULL, Context);
    if (!(((NTSTATUS)(Status)) >= 0))
        goto fail10;
    return STATUS_PENDING;
fail10:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail10\n");
fail9:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail9\n");
    GnttabStopSharing(Fdo, Context, Context->NumberPages);
fail8:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail8\n");
    RtlZeroMemory(Context, sizeof(*Context));
    __FreePoolWithTag(Context, (ULONG) 'XIfc');
fail7:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail7\n");
fail6:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail6\n");
fail5:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail5\n");
fail4:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail4\n");
    __FreeCapturedBuffer(In);
fail3:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail3\n");
    __FreeCapturedBuffer(In1);
fail2:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail2\n");
fail1:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail1 (%08x)\n", Status);
    return Status;
}
_IRQL_requires_max_(APC_LEVEL)
VOID
GnttabFreeGrant(
    __in PXENIFACE_FDO Fdo,
    __inout PXENIFACE_GNTTAB_CONTEXT Context
)
{
    NTSTATUS status;
    __Trace("PROJECT" "|" __FUNCTION__ ": ", "Context %p\n", Context);
    do { ((!(Context->Type == XENIFACE_GNTTAB_CONTEXT_GRANT)) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "Context->Type == XENIFACE_GNTTAB_CONTEXT_GRANT" "\n"), , 0, 0) : 1); ; } while (0);
    do { ((!(KeGetCurrentIrql() <= APC_LEVEL)) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "KeGetCurrentIrql() <= APC_LEVEL" "\n"), , 0, 0) : 1); ; } while (0);
    if (Context->Flags & XENIFACE_GNTTAB_USE_NOTIFY_OFFSET) {
        ((PCHAR)Context->KernelVa)[Context->NotifyOffset] = 0;
    }
    if (Context->Flags & XENIFACE_GNTTAB_USE_NOTIFY_PORT) {
        status = EvtchnNotify(Fdo, Context->NotifyPort, NULL);
        if (!(((NTSTATUS)(status)) >= 0))
            __Error("PROJECT" "|" __FUNCTION__ ": ", "failed to notify port %lu: 0x%x\n", Context->NotifyPort, status);
    }
    GnttabStopSharing(Fdo, Context, Context->NumberPages);
    RtlZeroMemory(Context, sizeof(*Context));
    __FreePoolWithTag(Context, (ULONG) 'XIfc');
}
DECLSPEC_NOINLINE
NTSTATUS
IoctlGnttabRevokeForeignAccess(
    __in PXENIFACE_FDO Fdo,
    __in PVOID Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __in ULONG ControlCode
    )
{
    NTSTATUS Status;
    XENIFACE_GNTTAB_CONTEXT SeekContext;
    PIRP PendingIrp;
    PXENIFACE_GNTTAB_CONTEXT Context = NULL;
    UNREFERENCED_PARAMETER(OutLen);
    Status = STATUS_INVALID_BUFFER_SIZE;
    SeekContext.Type = XENIFACE_GNTTAB_CONTEXT_GRANT;
    SeekContext.Process = PsGetCurrentProcess();
    if (ControlCode == CTL_CODE(FILE_DEVICE_UNKNOWN, 0x821, METHOD_BUFFERED, FILE_ANY_ACCESS)) {
        if (InLen != sizeof(XENIFACE_GNTTAB_REVOKE_FOREIGN_ACCESS_IN))
            goto fail1;
        SeekContext.UseRequestId = 1;
        SeekContext.RequestId = ((PXENIFACE_GNTTAB_REVOKE_FOREIGN_ACCESS_IN)Buffer)->RequestId;
        __Trace("PROJECT" "|" __FUNCTION__ ": ", "> Process %p, Id %lu\n", SeekContext.Process, SeekContext.RequestId);
    } else {
        if (InLen != sizeof(XENIFACE_GNTTAB_REVOKE_FOREIGN_ACCESS_IN_V2))
            goto fail1;
        SeekContext.UseRequestId = 0;
        SeekContext.UserVa = ((PXENIFACE_GNTTAB_REVOKE_FOREIGN_ACCESS_IN_V2)Buffer)->Address;
        __Trace("PROJECT" "|" __FUNCTION__ ": ", "> Process %p, Address %p\n", SeekContext.Process, SeekContext.UserVa);
    }
    Status = STATUS_NOT_FOUND;
    PendingIrp = IoCsqRemoveNextIrp(&Fdo->IrpQueue, &SeekContext);
    if (PendingIrp == NULL)
        goto fail2;
    Context = PendingIrp->Tail.Overlay.DriverContext[0];
    GnttabFreeGrant(Fdo, Context);
    PendingIrp->IoStatus.Status = STATUS_SUCCESS;
    PendingIrp->IoStatus.Information = 0;
    IoCompleteRequest(PendingIrp, IO_NO_INCREMENT);
    return STATUS_SUCCESS;
fail2:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail2\n");
fail1:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail1 (%08x)\n", Status);
    return Status;
}
DECLSPEC_NOINLINE
NTSTATUS
IoctlGnttabMapForeignPages(
    __in PXENIFACE_FDO Fdo,
    __in PVOID Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __inout PIRP Irp
    )
{
    NTSTATUS status;
    PXENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN In1 = NULL;
    PXENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN_V2 In = NULL;
    PXENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT Out = Irp->UserBuffer;
    ULONG NumberPages;
    PXENIFACE_GNTTAB_CONTEXT Context;
    ULONG ControlCode = IoGetCurrentIrpStackLocation(Irp)->Parameters.DeviceIoControl.IoControlCode;
    do { ((!(ControlCode == CTL_CODE(FILE_DEVICE_UNKNOWN, 0x822, METHOD_NEITHER, FILE_ANY_ACCESS) || ControlCode == CTL_CODE(FILE_DEVICE_UNKNOWN, 0x826, METHOD_NEITHER, FILE_ANY_ACCESS))) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "ControlCode == CTL_CODE(FILE_DEVICE_UNKNOWN, 0x822, METHOD_NEITHER, FILE_ANY_ACCESS) || ControlCode == CTL_CODE(FILE_DEVICE_UNKNOWN, 0x826, METHOD_NEITHER, FILE_ANY_ACCESS)" "\n"), , 0, 0) : 1); ; } while (0);
    status = STATUS_NO_MEMORY;
    Context = __AllocatePoolWithTag(NonPagedPool, sizeof(*Context), (ULONG) 'XIfc');
    if (Context == NULL)
        goto fail1;
    Context->Type = XENIFACE_GNTTAB_CONTEXT_MAP;
    Context->Process = PsGetCurrentProcess();
    if (ControlCode == CTL_CODE(FILE_DEVICE_UNKNOWN, 0x822, METHOD_NEITHER, FILE_ANY_ACCESS)) {
        status = STATUS_INVALID_BUFFER_SIZE;
        if (InLen < sizeof(XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN)
            || OutLen != sizeof(XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT))
            goto fail2;
        In1 = Buffer;
        NumberPages = (InLen - (ULONG)FIELD_OFFSET(XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN, References)) / sizeof(ULONG);
        status = __CaptureUserBuffer(Buffer, InLen, &In1);
        if (!(((NTSTATUS)(status)) >= 0))
            goto fail3;
        Context->UseRequestId = 1;
        Context->RequestId = In1->RequestId;
        status = STATUS_NO_MEMORY;
        In = __AllocatePoolWithTag(NonPagedPool, sizeof(*In), (ULONG) 'XIfc');
        if (In == NULL)
            goto fail4;
        In->RemoteDomain = In1->RemoteDomain;
        In->NumberPages = In1->NumberPages;
        In->NotifyOffset = In1->NotifyOffset;
        In->NotifyPort = In1->NotifyPort;
        In->Flags = In1->Flags;
        memcpy(&In->References, &In1->References, NumberPages * sizeof(ULONG));
        __FreeCapturedBuffer(In1);
        In1 = NULL;
    } else {
        status = STATUS_INVALID_BUFFER_SIZE;
        if (InLen < sizeof(XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN_V2)
            || OutLen != sizeof(XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT_V2))
            goto fail2;
        In = Buffer;
        NumberPages = (InLen - (ULONG)FIELD_OFFSET(XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN_V2, References)) / sizeof(ULONG);
        status = __CaptureUserBuffer(Buffer, InLen, &In);
        if (!(((NTSTATUS)(status)) >= 0))
            goto fail3;
        Context->UseRequestId = 0;
        Context->RequestId = 0;
    }
    status = STATUS_INVALID_PARAMETER;
    if (In->NumberPages == 0 ||
        In->NumberPages > 1024 * 1024 ||
        In->NumberPages != NumberPages) {
        goto fail5;
    }
    if ((In->Flags & XENIFACE_GNTTAB_USE_NOTIFY_OFFSET) &&
        (In->NotifyOffset >= In->NumberPages * PAGE_SIZE)) {
        goto fail6;
    }
    status = STATUS_INVALID_BUFFER_SIZE;
    if (InLen != (ULONG)FIELD_OFFSET(XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN_V2, References[In->NumberPages]))
        goto fail7;
    Context->RemoteDomain = In->RemoteDomain;
    Context->NumberPages = In->NumberPages;
    Context->Flags = In->Flags;
    Context->NotifyOffset = In->NotifyOffset;
    Context->NotifyPort = In->NotifyPort;
    __Trace("PROJECT" "|" __FUNCTION__ ": ", "> RemoteDomain %d, NumberPages %lu, Flags 0x%x, Offset 0x%x, Port %d, Process %p, Id %lu\n", Context->RemoteDomain, Context->NumberPages, Context->Flags, Context->NotifyOffset, Context->NotifyPort, Context->Process, Context->RequestId);
    for (ULONG PageIndex = 0; PageIndex < In->NumberPages; PageIndex++)
        __Info("PROJECT" "|" __FUNCTION__ ": ", "> Ref %d\n", In->References[PageIndex]);
    status = STATUS_INVALID_PARAMETER;
    if (FindGnttabIrp(Fdo, Context) != NULL)
        goto fail8;
    status = (&Fdo->GnttabInterface)->GnttabMapForeignPages((PINTERFACE)(&Fdo->GnttabInterface), Context->RemoteDomain, Context->NumberPages, In->References, Context->Flags & XENIFACE_GNTTAB_READONLY, &Context->Address);
    if (!(((NTSTATUS)(status)) >= 0))
        goto fail9;
    status = STATUS_INSUFFICIENT_RESOURCES;
    Context->KernelVa = MmMapIoSpace(Context->Address, Context->NumberPages * PAGE_SIZE, MmCached);
    if (Context->KernelVa == NULL)
        goto fail10;
    status = STATUS_NO_MEMORY;
    Context->Mdl = IoAllocateMdl(Context->KernelVa, Context->NumberPages * PAGE_SIZE, 0, 0, NULL);
    if (Context->Mdl == NULL)
        goto fail11;
    MmBuildMdlForNonPagedPool(Context->Mdl);
#pragma prefast(suppress: 6320)
    try {
        Context->UserVa = MmMapLockedPagesSpecifyCache(Context->Mdl,
                                                       UserMode,
                                                       MmCached,
                                                       NULL,
                                                       0,
                                                       NormalPagePriority);
    } except (EXCEPTION_EXECUTE_HANDLER) {
        status = GetExceptionCode();
        goto fail12;
    }
    __Trace("PROJECT" "|" __FUNCTION__ ": ", "< Context %p, Irp %p, Address %p, KernelVa %p, UserVa %p\n", Context, Irp, Context->Address, Context->KernelVa, Context->UserVa);
#pragma prefast(suppress: 6320)
    try {
        ProbeForWrite(Out, OutLen, 1);
        Out->Address = Context->UserVa;
    } except(EXCEPTION_EXECUTE_HANDLER) {
        status = GetExceptionCode();
        __Error("PROJECT" "|" __FUNCTION__ ": ", "Exception 0x%lx while probing/writing output buffer at %p, size 0x%lx\n", status, Out, OutLen);
        goto fail13;
    }
    Irp->Tail.Overlay.DriverContext[0] = Context;
    status = IoCsqInsertIrpEx(&Fdo->IrpQueue, Irp, NULL, Context);
    if (!(((NTSTATUS)(status)) >= 0))
        goto fail14;
    __FreeCapturedBuffer(In);
    return STATUS_PENDING;
fail14:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail14\n");
fail13:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail13\n");
    MmUnmapLockedPages(Context->UserVa, Context->Mdl);
fail12:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail12\n");
    IoFreeMdl(Context->Mdl);
fail11:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail11\n");
    MmUnmapIoSpace(Context->KernelVa, Context->NumberPages * PAGE_SIZE);
fail10:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail10\n");
    do { ((!((((NTSTATUS)((&Fdo->GnttabInterface)->GnttabUnmapForeignPages((PINTERFACE)(&Fdo->GnttabInterface), Context->Address))) >= 0))) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "(((NTSTATUS)((&Fdo->GnttabInterface)->GnttabUnmapForeignPages((PINTERFACE)(&Fdo->GnttabInterface), Context->Address))) >= 0)" "\n"), , 0, 0) : 1); ; } while (0);
fail9:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail9\n");
fail8:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail8\n");
fail7:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail7\n");
fail6:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail6\n");
fail5:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail5\n");
    __FreeCapturedBuffer(In);
fail4:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail4\n");
    __FreeCapturedBuffer(In1);
fail3:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail3\n");
fail2:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail2\n");
    RtlZeroMemory(Context, sizeof(*Context));
    __FreePoolWithTag(Context, (ULONG) 'XIfc');
fail1:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail1 (%08x)\n", status);
    return status;
}
_IRQL_requires_max_(APC_LEVEL)
DECLSPEC_NOINLINE
VOID
GnttabFreeMap(
    __in PXENIFACE_FDO Fdo,
    __inout PXENIFACE_GNTTAB_CONTEXT Context
    )
{
    NTSTATUS status;
    do { ((!(Context->Type == XENIFACE_GNTTAB_CONTEXT_MAP)) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "Context->Type == XENIFACE_GNTTAB_CONTEXT_MAP" "\n"), , 0, 0) : 1); ; } while (0);
    do { ((!(KeGetCurrentIrql() <= APC_LEVEL)) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "KeGetCurrentIrql() <= APC_LEVEL" "\n"), , 0, 0) : 1); ; } while (0);
    __Trace("PROJECT" "|" __FUNCTION__ ": ", "Context %p\n", Context);
    if (Context->Flags & XENIFACE_GNTTAB_USE_NOTIFY_OFFSET) {
        ((PCHAR)Context->KernelVa)[Context->NotifyOffset] = 0;
    }
    MmUnmapLockedPages(Context->UserVa, Context->Mdl);
    IoFreeMdl(Context->Mdl);
    MmUnmapIoSpace(Context->KernelVa, Context->NumberPages * PAGE_SIZE);
    status = (&Fdo->GnttabInterface)->GnttabUnmapForeignPages((PINTERFACE)(&Fdo->GnttabInterface), Context->Address);
    do { ((!((((NTSTATUS)(status)) >= 0))) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "(((NTSTATUS)(status)) >= 0)" "\n"), , 0, 0) : 1); ; } while (0);
    if (Context->Flags & XENIFACE_GNTTAB_USE_NOTIFY_PORT) {
        status = EvtchnNotify(Fdo, Context->NotifyPort, NULL);
        if (!(((NTSTATUS)(status)) >= 0))
            __Error("PROJECT" "|" __FUNCTION__ ": ", "failed to notify port %lu: 0x%x\n", Context->NotifyPort, status);
    }
    RtlZeroMemory(Context, sizeof(*Context));
    __FreePoolWithTag(Context, (ULONG) 'XIfc');
}
DECLSPEC_NOINLINE
NTSTATUS
IoctlGnttabUnmapForeignPages(
    __in PXENIFACE_FDO Fdo,
    __in PVOID Buffer,
    __in ULONG InLen,
    __in ULONG OutLen,
    __in ULONG ControlCode
    )
{
    NTSTATUS status;
    XENIFACE_GNTTAB_CONTEXT SeekContext;
    PXENIFACE_GNTTAB_CONTEXT Context;
    PIRP PendingIrp;
    do { ((!(ControlCode == CTL_CODE(FILE_DEVICE_UNKNOWN, 0x823, METHOD_BUFFERED, FILE_ANY_ACCESS) || ControlCode == CTL_CODE(FILE_DEVICE_UNKNOWN, 0x827, METHOD_BUFFERED, FILE_ANY_ACCESS))) ? (__Error("PROJECT" "|" __FUNCTION__ ": ", "ASSERTION FAILED: " "ControlCode == CTL_CODE(FILE_DEVICE_UNKNOWN, 0x823, METHOD_BUFFERED, FILE_ANY_ACCESS) || ControlCode == CTL_CODE(FILE_DEVICE_UNKNOWN, 0x827, METHOD_BUFFERED, FILE_ANY_ACCESS)" "\n"), , 0, 0) : 1); ; } while (0);
    SeekContext.Type = XENIFACE_GNTTAB_CONTEXT_MAP;
    SeekContext.Process = PsGetCurrentProcess();
    if (ControlCode == CTL_CODE(FILE_DEVICE_UNKNOWN, 0x823, METHOD_BUFFERED, FILE_ANY_ACCESS)) {
        status = STATUS_INVALID_BUFFER_SIZE;
        if (InLen != sizeof(XENIFACE_GNTTAB_UNMAP_FOREIGN_PAGES_IN) || OutLen != 0) {
            goto fail1;
        }
        PXENIFACE_GNTTAB_UNMAP_FOREIGN_PAGES_IN In = Buffer;
        SeekContext.UseRequestId = 1;
        SeekContext.RequestId = In->RequestId;
        __Trace("PROJECT" "|" __FUNCTION__ ": ", "> Process %p, Id %lu\n", SeekContext.Process, SeekContext.RequestId);
    } else {
        status = STATUS_INVALID_BUFFER_SIZE;
        if (InLen != sizeof(XENIFACE_GNTTAB_UNMAP_FOREIGN_PAGES_IN_V2) || OutLen != 0) {
            goto fail1;
        }
        PXENIFACE_GNTTAB_UNMAP_FOREIGN_PAGES_IN_V2 In = Buffer;
        SeekContext.UseRequestId = 0;
        SeekContext.UserVa = In->Address;
        __Trace("PROJECT" "|" __FUNCTION__ ": ", "> Process %p, UserVa %p\n", SeekContext.Process, SeekContext.UserVa);
    }
    status = STATUS_NOT_FOUND;
    PendingIrp = IoCsqRemoveNextIrp(&Fdo->IrpQueue, &SeekContext);
    if (PendingIrp == NULL)
        goto fail2;
    Context = PendingIrp->Tail.Overlay.DriverContext[0];
    GnttabFreeMap(Fdo, Context);
    PendingIrp->IoStatus.Status = STATUS_SUCCESS;
    PendingIrp->IoStatus.Information = 0;
    IoCompleteRequest(PendingIrp, IO_NO_INCREMENT);
    return STATUS_SUCCESS;
fail2:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail2\n");
fail1:
    __Error("PROJECT" "|" __FUNCTION__ ": ", "Fail1 (%08x)\n", status);
    return status;
}
