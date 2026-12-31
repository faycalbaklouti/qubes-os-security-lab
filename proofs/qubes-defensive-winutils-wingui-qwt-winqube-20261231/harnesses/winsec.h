/*
 * Model of the Windows security descriptor APIs that exec.c (windows-utils) and util.c (gui agent) use to build
 * an ACL and a security descriptor. Include it after winshim.h.
 *
 * Every allocation is counted: g_live is the number of blocks that were allocated and not freed yet. LocalFree()
 * of a pointer that was not allocated by the model is counted in g_bad_frees and not passed to free(). A case
 * makes one call fail by setting g_fail_*.
 */
#pragma once

typedef struct { int dummy; } SID;
typedef struct { int dummy[4]; } ACL, *PACL;
typedef struct { BYTE Value[6]; } SID_IDENTIFIER_AUTHORITY;
typedef struct { PACL Dacl; char data[16]; } SECURITY_DESCRIPTOR;
typedef PVOID PSECURITY_DESCRIPTOR;
typedef struct { DWORD nLength; LPVOID lpSecurityDescriptor; BOOL bInheritHandle; } SECURITY_ATTRIBUTES;
typedef struct
{
    DWORD grfAccessPermissions;
    DWORD grfAccessMode;
    DWORD grfInheritance;
    struct
    {
        void *pMultipleTrustee;
        int MultipleTrusteeOperation;
        int TrusteeForm;
        int TrusteeType;
        WCHAR *ptstrName;
    } Trustee;
} EXPLICIT_ACCESS;

#define SECURITY_WORLD_SID_AUTHORITY { { 0, 0, 0, 0, 0, 1 } }
#define SECURITY_NT_AUTHORITY { { 0, 0, 0, 0, 0, 5 } }
#define SECURITY_WORLD_RID 0
#define SECURITY_AUTHENTICATED_USER_RID 11
#define FILE_CREATE_PIPE_INSTANCE 4
#define FILE_GENERIC_READ 0x120089
#define FILE_GENERIC_WRITE 0x120116
#define SYNCHRONIZE 0x100000
#define SET_ACCESS 2
#define NO_INHERITANCE 0
#define TRUSTEE_IS_SID 0
#define TRUSTEE_IS_WELL_KNOWN_GROUP 5
#define SECURITY_DESCRIPTOR_MIN_LENGTH 20
#define SECURITY_DESCRIPTOR_REVISION 1
#define LPTR 0x40
#define LMEM_ZEROINIT 0x40

static int g_live, g_bad_frees;
static int g_local_allocs;
static int g_fail_sid, g_fail_set_entries, g_fail_local_alloc_n, g_fail_init_sd, g_fail_set_dacl;
static void *g_blocks[64];

static void *model_alloc(size_t size)
{
    void *p = calloc(1, size);

    for (size_t i = 0; i < ARRAYSIZE(g_blocks); i++)
    {
        if (!g_blocks[i])
        {
            g_blocks[i] = p;
            break;
        }
    }
    g_live++;
    return p;
}

static void *LocalAlloc(UINT flags, SIZE_T size)
{
    (void)flags;
    if (++g_local_allocs == g_fail_local_alloc_n)
    {
        SetLastError(ERROR_NOT_ENOUGH_MEMORY);
        return NULL;
    }
    return model_alloc(size);
}

static void *LocalFree(void *block)
{
    for (size_t i = 0; i < ARRAYSIZE(g_blocks); i++)
    {
        if (g_blocks[i] == block && block)
        {
            g_blocks[i] = NULL;
            g_live--;
            free(block);
            return NULL;
        }
    }
    g_bad_frees++;
    return block;
}

static VARIANT_SHIM BOOL AllocateAndInitializeSid(SID_IDENTIFIER_AUTHORITY *authority, BYTE count, DWORD r0, DWORD r1,
    DWORD r2, DWORD r3, DWORD r4, DWORD r5, DWORD r6, DWORD r7, SID **sid)
{
    (void)authority; (void)count; (void)r0; (void)r1; (void)r2; (void)r3; (void)r4; (void)r5; (void)r6; (void)r7;
    if (g_fail_sid)
    {
        SetLastError(ERROR_NOT_ENOUGH_MEMORY);
        return FALSE;
    }
    *sid = model_alloc(sizeof(SID));
    return TRUE;
}

static VARIANT_SHIM void *FreeSid(SID *sid)
{
    LocalFree(sid);
    return NULL;
}

static VARIANT_SHIM DWORD SetEntriesInAcl(ULONG count, EXPLICIT_ACCESS *entries, PACL oldAcl, PACL *newAcl)
{
    (void)count; (void)entries; (void)oldAcl;
    if (g_fail_set_entries)
        return g_fail_set_entries;
    *newAcl = model_alloc(sizeof(ACL));
    return ERROR_SUCCESS;
}

static VARIANT_SHIM BOOL InitializeSecurityDescriptor(PSECURITY_DESCRIPTOR descriptor, DWORD revision)
{
    (void)descriptor; (void)revision;
    if (g_fail_init_sd)
    {
        SetLastError(g_fail_init_sd);
        return FALSE;
    }
    return TRUE;
}

static VARIANT_SHIM BOOL SetSecurityDescriptorDacl(PSECURITY_DESCRIPTOR descriptor, BOOL present, PACL acl,
    BOOL defaulted)
{
    (void)present; (void)defaulted;
    if (g_fail_set_dacl)
    {
        SetLastError(g_fail_set_dacl);
        return FALSE;
    }
    ((SECURITY_DESCRIPTOR *)descriptor)->Dacl = acl;
    return TRUE;
}
