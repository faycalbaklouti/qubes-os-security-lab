/*
 * Lane 12 — Subtest 2D-2: Windows PV Drivers PV-F4 / PV-F3 (40-MEDIUM-OPTIN)
 * xeniface src/xeniface/wmi.c bounds (AccessWmiBuffer USHORT wraparound,
 * GetUTF8String 21846*3=65538 USHORT pool overflow, DataBlockOffset bounds,
 * WmiRegInfo NULL dereference).
 *
 * Verbatim source-bound extraction from Qubes-pinned xeniface 7b8732cba3e0 (pre-fix)
 * and pvdrivers-xeniface.patch (-DFIX_APPLIED, post-fix).
 */
#define _GNU_SOURCE
#include <stdarg.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "pc_guard.h"

_Static_assert(sizeof(wchar_t) == 2, "Must compile with -fshort-wchar for Windows UTF-16 WCHAR");

#undef va_arg
#define va_arg(_ap, _t) ((_t)__builtin_va_arg(_ap, __typeof__((_t)0 + 0)))

typedef void VOID, *PVOID;
typedef unsigned char BOOLEAN, UCHAR, *PUCHAR;
typedef char CHAR, *PCHAR;
typedef uint16_t USHORT;
typedef int16_t SHORT;
typedef uint32_t ULONG, *PULONG;
typedef int32_t LONG, NTSTATUS;
typedef uint64_t ULONGLONG, ULONG64;
typedef int64_t LONGLONG;
typedef uintptr_t ULONG_PTR;
typedef wchar_t WCHAR, *PWCHAR, *LPWSTR;

typedef union { struct { ULONG LowPart; LONG HighPart; }; LONGLONG QuadPart; } LARGE_INTEGER;
typedef struct { ULONG Data1; USHORT Data2, Data3; UCHAR Data4[8]; } GUID;
typedef struct { USHORT Length, MaximumLength; PWCHAR Buffer; } UNICODE_STRING, *PUNICODE_STRING;
typedef const UNICODE_STRING *PCUNICODE_STRING;
typedef struct { USHORT Length, MaximumLength; PCHAR Buffer; } OEM_STRING, *POEM_STRING;
typedef struct _DEVICE_OBJECT *PDEVICE_OBJECT;

#define IN
#define OUT
#define FALSE 0
#define TRUE 1
#define FORCEINLINE inline
#define MAXUSHORT 0xffff
#define NonPagedPool 0
#define WMI_POOL_TAG 0x50656e58u

#define STATUS_SUCCESS                ((NTSTATUS)0x00000000)
#define STATUS_INVALID_PARAMETER      ((NTSTATUS)0xC000000D)
#define STATUS_INVALID_DEVICE_REQUEST ((NTSTATUS)0xC0000010)
#define STATUS_BUFFER_TOO_SMALL       ((NTSTATUS)0xC0000023)
#define STATUS_INSUFFICIENT_RESOURCES ((NTSTATUS)0xC000009A)
#define STATUS_WMI_INSTANCE_NOT_FOUND ((NTSTATUS)0xC0000295)
#define STATUS_WMI_ITEMID_NOT_FOUND   ((NTSTATUS)0xC0000296)
#define NT_SUCCESS(_s) ((NTSTATUS)(_s) >= 0)
#define RtlCopyMemory(_d, _s, _n) memcpy((_d), (_s), (_n))
#define RtlCopyBytes RtlCopyMemory
#define RTL_CONSTANT_STRING(_s) { sizeof(_s) - sizeof((_s)[0]), sizeof(_s), (PWCHAR)(_s) }
#define KeQuerySystemTime(_t) ((_t)->QuadPart = 0)
#define Trace(...) ((void)0)
#define Info(...) ((void)0)

typedef struct _WNODE_HEADER {
    ULONG BufferSize;
    ULONG ProviderId;
    union { ULONG64 HistoricalContext; struct { ULONG Version; ULONG Linkage; }; };
    union { ULONG CountLost; PVOID KernelHandle; LARGE_INTEGER TimeStamp; };
    GUID Guid;
    ULONG ClientContext;
    ULONG Flags;
} WNODE_HEADER;

typedef struct {
    WNODE_HEADER WnodeHeader;
    ULONG OffsetInstanceName, InstanceIndex, MethodId, DataBlockOffset, SizeDataBlock;
    UCHAR VariableData[];
} WNODE_METHOD_ITEM;

typedef struct { WNODE_HEADER WnodeHeader; ULONG SizeNeeded; } WNODE_TOO_SMALL;
#define WNODE_FLAG_TOO_SMALL 0x00000020
typedef struct {
    GUID Guid;
    ULONG Flags;
    ULONG InstanceCount;
    union { ULONG InstanceNameList; ULONG BaseNameOffset; ULONG_PTR Pdo; ULONG_PTR InstanceInfo; };
} WMIREGGUID;
typedef struct {
    ULONG BufferSize, NextWmiRegInfo, RegistryPath, MofResourceName, GuidCount;
    WMIREGGUID WmiRegGuid[];
} WMIREGINFO;
#define WMIREG_FLAG_INSTANCE_PDO    0x00000020
#define WMIREG_FLAG_EVENT_ONLY_GUID 0x00000040
#define WMIREGISTER 0
typedef struct {
    struct { struct { ULONG_PTR ProviderId; PVOID DataPath; ULONG BufferSize; PVOID Buffer; } WMI; } Parameters;
} IO_STACK_LOCATION, *PIO_STACK_LOCATION;

enum {
    GetValue = 1, GetChildren, SetValue, EndSession, SetWatch, RemoveWatch, RemoveValue,
    Log, StartTransaction, CommitTransaction, AbortTransaction, GetFirstChild, GetNextSibling
};
enum { AddSession = 1 };

static const GUID XenStoreBase_GUID            = { 0xAB8136BF, 0x8EA7, 0x420D, { 0xAD, 0xAD, 0x89, 0xC8, 0x3E, 0x58, 0x79, 0x25 } };
static const GUID XenStoreSession_GUID         = { 0x12138A69, 0x97B2, 0x49DD, { 0xB9, 0xDE, 0x54, 0x74, 0x9A, 0xAB, 0xC7, 0x89 } };
static const GUID XenStoreWatchEvent_GUID      = { 0x8C436757, 0x56BA, 0x4273, { 0x9E, 0x58, 0xCA, 0x4E, 0x68, 0x92, 0x60, 0xE5 } };
static const GUID XenStoreUnsuspendedEvent_GUID= { 0x6456AAFA, 0x4D71, 0x497C, { 0xA3, 0x4E, 0x26, 0xAA, 0x99, 0x5B, 0x14, 0xA4 } };
#define OBJECT_GUID(_Name) _Name ## _GUID

typedef struct { int Unused; } XENBUS_STORE_INTERFACE;
typedef struct {
    PDEVICE_OBJECT PhysicalDeviceObject;
    XENBUS_STORE_INTERFACE StoreInterface;
    BOOLEAN InterfacesAcquired;
    int SessionLock;
} XENIFACE_FDO, *PXENIFACE_FDO;
typedef struct { PVOID Transaction; } XENSTORE_SESSION, *PXENSTORE_SESSION;

static PVOID __AllocatePoolWithTag(int Type, size_t Size, ULONG Tag) { (void)Type; (void)Tag; return calloc(1, Size); }
static VOID __FreePoolWithTag(PVOID Buffer, ULONG Tag) { (void)Tag; free(Buffer); }
static VOID RtlInitUnicodeString(PUNICODE_STRING u, PWCHAR s) {
    size_t n = 0;
    while (s[n]) n++;
    u->Buffer = s;
    u->Length = (USHORT)(n * 2);
    u->MaximumLength = (USHORT)(n * 2 + 2);
}
static VOID ObReferenceObject(PVOID Object) { (void)Object; }
static VOID ReleaseMutex(int *Lock) { (void)Lock; }
static UNICODE_STRING g_regpath = RTL_CONSTANT_STRING(L"\\Registry\\Machine\\SYSTEM\\CurrentControlSet\\Services\\xeniface");
static PUNICODE_STRING RegistryGetPath(VOID) { return &g_regpath; }
static XENSTORE_SESSION g_session;
static PXENSTORE_SESSION FindSessionByInstanceAndLock(PXENIFACE_FDO Fdo, PUNICODE_STRING Instance) { (void)Fdo; (void)Instance; return &g_session; }
static CHAR g_value[] = "1";
static NTSTATUS StoreRead(XENBUS_STORE_INTERFACE *I, PVOID T, PCHAR Prefix, PCHAR Node, PCHAR *Value) {
    (void)I; (void)T; (void)Prefix; (void)Node;
    *Value = g_value;
    return STATUS_SUCCESS;
}
static VOID StoreFree(XENBUS_STORE_INTERFACE *I, PCHAR Value) { (void)I; (void)Value; }
#define XENBUS_STORE(_Method, ...) Store ## _Method(__VA_ARGS__)

#include EXTRACTED_WMI_TYPES

static int AccessWmiBuffer(PUCHAR Buffer, int readbuffer, ULONG *RequiredSize, size_t BufferSize, ...);
static VOID GetCountedUnicodeString(PUNICODE_STRING unicode, PUCHAR location);

#define HANDLER(_Name) static NTSTATUS _Name(PXENIFACE_FDO Fdo, PUNICODE_STRING instance, UCHAR *InBuffer, \
    ULONG InBufferSize, UCHAR *OutBuffer, ULONG OutBufferSize, ULONG_PTR *BytesWritten) \
    { (void)Fdo; (void)instance; (void)InBuffer; (void)InBufferSize; (void)OutBuffer; (void)OutBufferSize; \
      *BytesWritten = 0; return STATUS_WMI_ITEMID_NOT_FOUND; }
HANDLER(SessionExecuteSetValue) HANDLER(SessionExecuteGetChildren) HANDLER(SessionExecuteSetWatch)
HANDLER(SessionExecuteEndSession) HANDLER(SessionExecuteRemoveWatch) HANDLER(SessionExecuteRemoveValue)
HANDLER(SessionExecuteLog) HANDLER(SessionExecuteStartTransaction) HANDLER(SessionExecuteCommitTransaction)
HANDLER(SessionExecuteAbortTransaction) HANDLER(SessionExecuteGetFirstChild) HANDLER(SessionExecuteGetNextSibling)

static NTSTATUS BaseExecuteAddSession(PXENIFACE_FDO Fdo, UCHAR *InBuffer, ULONG InBufferSize, UCHAR *OutBuffer,
                                      ULONG OutBufferSize, ULONG_PTR *BytesWritten) {
    ULONG RequiredSize, *id;
    UCHAR *name;
    UNICODE_STRING u;
    (void)Fdo;
    *BytesWritten = 0;
    if (!AccessWmiBuffer(InBuffer, TRUE, &RequiredSize, InBufferSize, WMI_STRING, &name, WMI_DONE))
        return STATUS_INVALID_DEVICE_REQUEST;
    GetCountedUnicodeString(&u, name);
    if (!AccessWmiBuffer(OutBuffer, FALSE, &RequiredSize, OutBufferSize, WMI_UINT32, &id, WMI_DONE))
        return STATUS_BUFFER_TOO_SMALL;
    *id = 1;
    *BytesWritten = RequiredSize;
    return STATUS_SUCCESS;
}

#ifdef FIX_APPLIED
#include POST_WMI_INC
#else
#include PRE_WMI_INC
#endif

static WNODE_METHOD_ITEM *make_wmi_item(ULONG size, ULONG id, USHORT nameLen, ULONG dataOff, ULONG dataSize) {
    WNODE_METHOD_ITEM *m = calloc(1, size);
    PUCHAR b = (PUCHAR)m, n = b + sizeof(*m);
    m->WnodeHeader.BufferSize = size;
    m->OffsetInstanceName = sizeof(*m);
    m->MethodId = id;
    m->DataBlockOffset = dataOff;
    m->SizeDataBlock = dataSize;
    memcpy(n, &nameLen, 2);
    if (size >= sizeof(*m) + 6) memcpy(n + 2, L"s1", 4);
    if (dataOff + 4 <= size) memcpy(b + dataOff, dataSize > 4 ? "\x00\x01k\x00" : "\x02\x00k\x00", 4);
    return m;
}

static void case_ushort_inst_wrap(void *ctx) {
    (void)ctx;
    static XENIFACE_FDO fdo = { .InterfacesAcquired = TRUE };
    ULONG H = (ULONG)sizeof(WNODE_METHOD_ITEM);
    WNODE_METHOD_ITEM *m = make_wmi_item(H + 2, GetValue, 0xFFFE, H + 2, 0);
    ULONG_PTR written = 0;
    NTSTATUS st = SessionExecuteMethod(&fdo, (UCHAR *)m, H + 2, &written);
    free(m);
    if (st == STATUS_SUCCESS) _exit(2);
}

static void case_data_offset_oob(void *ctx) {
    (void)ctx;
    static XENIFACE_FDO fdo = { .InterfacesAcquired = TRUE };
    ULONG H = (ULONG)sizeof(WNODE_METHOD_ITEM);
    WNODE_METHOD_ITEM *m = make_wmi_item(H + 8, AddSession, 0, H + 64, 4);
    ULONG_PTR written = 0;
    NTSTATUS st = BaseExecuteMethod(&fdo, (UCHAR *)m, H + 8, &written);
    free(m);
    if (st == STATUS_SUCCESS) _exit(2);
}

static void case_utf8_len_wrap_65538(void *ctx) {
    (void)ctx;
    ULONG n = 21846; /* 21846 * 3 = 65538 -> wraps USHORT bytecount to 2! */
    USHORT bytes = (USHORT)(n * sizeof(WCHAR));
    PUCHAR p = malloc(sizeof(USHORT) + bytes);
    memcpy(p, &bytes, sizeof(USHORT));
    WCHAR ch = 0x4E2D;
    for (ULONG i = 0; i < n; i++) {
        memcpy(p + sizeof(USHORT) + i * sizeof(WCHAR), &ch, sizeof(WCHAR));
    }
    OEM_STRING utf8 = {0, 0, NULL};
    NTSTATUS st = GetCountedUTF8String(&utf8, p);
    if (utf8.Buffer) FreeUTF8String(&utf8);
    free(p);
    if (st == STATUS_SUCCESS) _exit(2);
}

static void case_reginfo_null_deref(void *ctx) {
    (void)ctx;
    static XENIFACE_FDO fdo;
    IO_STACK_LOCATION stack;
    ULONG_PTR written = 0;
    PUCHAR buf = calloc(1, 8);
    memset(&stack, 0, sizeof(stack));
    stack.Parameters.WMI.DataPath = (PVOID)WMIREGISTER;
    stack.Parameters.WMI.BufferSize = 8;
    stack.Parameters.WMI.Buffer = buf;
    NTSTATUS st = WmiRegInfo(&fdo, &stack, &written);
    free(buf);
    if (st != STATUS_BUFFER_TOO_SMALL) _exit(2);
}

static void case_valid_getvalue_ok(void *ctx) {
    (void)ctx;
    static XENIFACE_FDO fdo = { .InterfacesAcquired = TRUE };
    ULONG H = (ULONG)sizeof(WNODE_METHOD_ITEM);
    WNODE_METHOD_ITEM *m = make_wmi_item(H + 6 + 4 + 64, GetValue, 4, H + 6, 4);
    ULONG_PTR written = 0;
    NTSTATUS st = SessionExecuteMethod(&fdo, (UCHAR *)m, H + 6 + 4 + 64, &written);
    free(m);
    if (st != STATUS_SUCCESS) _exit(2);
}

int main(void) {
#ifdef FIX_APPLIED
    const int is_post = 1;
#else
    const int is_post = 0;
#endif

    struct { const char *name; void (*fn)(void *); int is_bug; } cs[] = {
        {"PV_F4_wmi_instance_ushort_wrap_0xfffe", case_ushort_inst_wrap,    1},
        {"PV_F4_wmi_data_offset_past_buffer",     case_data_offset_oob,     1},
        {"PV_F4_wmi_utf8_ushort_wrap_65538B",     case_utf8_len_wrap_65538, 1},
        {"PV_F4_wmi_reginfo_small_buf_null_deref",case_reginfo_null_deref,  1},
        {"PV_F4_wmi_valid_getvalue_regression",   case_valid_getvalue_ok,   0},
    };

    int failures = 0;
    for (size_t i = 0; i < sizeof(cs) / sizeof(cs[0]); i++) {
        pc_guard_report_t r;
        if (pc_guard_run_forked(cs[i].fn, NULL, &r) != 0) return 10;
        pc_guard_print_report(cs[i].name, &r);
        if (r.pc_controlled != 0) {
            failures++;
        }
        if (!is_post) {
            if (cs[i].is_bug && r.exit_status == 0) failures++;
            if (!cs[i].is_bug && r.exit_status != 0) failures++;
        } else {
            if (r.exit_status != 0) failures++;
        }
    }

    printf("PV_F4_XENIFACE_WMI_SUMMARY [%s]: failures=%d PC_CONTROLLED=0\n",
           is_post ? "POST_FIX_APPLIED" : "PRE_FIX", failures);
    return failures == 0 ? 0 : 1;
}
