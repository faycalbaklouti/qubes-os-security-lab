/*
 * Source-bound test for CreatePublicAcl() of qubes-gui-agent-windows (gui-agent/util.c), cut out of the file at
 * the base commit and at the patched commit (SRC_INC).
 *
 * The model of the security descriptor APIs is in winsec.h. The caller of CreatePublicAcl() in util.c does not
 * set its SECURITY_ATTRIBUTES pointer before the call, so each case starts with a pointer that holds some other
 * value, which stands for what is on the stack.
 *
 * Run:  ./h_gui_acl CASE      (one case per process)
 */
#include "winshim.h"
#include "winsec.h"

#define EVENT_MODIFY_STATE 2

#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wsign-compare"
#include SRC_INC
#pragma GCC diagnostic pop

static SECURITY_ATTRIBUTES *stack_garbage(void)
{
    return (SECURITY_ATTRIBUTES *)(uintptr_t)0xdeadbee0;
}

static int case_acl_fails(void)
{
    SECURITY_ATTRIBUTES *sa = stack_garbage();
    ULONG status;

    g_fail_set_entries = ERROR_ACCESS_DENIED;
    status = CreatePublicAcl(EVENT_MODIFY_STATE, &sa);

    CHECK(status == ERROR_ACCESS_DENIED, "the error of SetEntriesInAcl() is returned");
    CHECK(sa == NULL, "no SECURITY_ATTRIBUTES are returned");
    CHECK(g_bad_frees == 0, "nothing that was not allocated is freed");
    CHECK(g_live == 0, "nothing is left");
    return harness_finish();
}

static int case_init_descriptor_fails(void)
{
    SECURITY_ATTRIBUTES *sa = stack_garbage();
    ULONG status;

    g_fail_init_sd = ERROR_INVALID_DATA;
    status = CreatePublicAcl(EVENT_MODIFY_STATE, &sa);

    CHECK(status == ERROR_INVALID_DATA, "the error of InitializeSecurityDescriptor() is returned");
    CHECK(g_bad_frees == 0, "nothing that was not allocated is freed");
    CHECK(g_live == 0, "nothing is left");
    return harness_finish();
}

static int case_set_dacl_fails(void)
{
    SECURITY_ATTRIBUTES *sa = stack_garbage();
    ULONG status;

    g_fail_set_dacl = ERROR_INVALID_PARAMETER;
    status = CreatePublicAcl(EVENT_MODIFY_STATE, &sa);

    CHECK(status == ERROR_INVALID_PARAMETER, "the error of SetSecurityDescriptorDacl() is returned");
    CHECK(g_bad_frees == 0, "nothing that was not allocated is freed");
    CHECK(g_live == 0, "nothing is left");
    return harness_finish();
}

static int case_attributes_alloc_fails(void)
{
    SECURITY_ATTRIBUTES *sa = stack_garbage();
    ULONG status;

    g_fail_local_alloc_n = 2;
    status = CreatePublicAcl(EVENT_MODIFY_STATE, &sa);

    CHECK(status == ERROR_NOT_ENOUGH_MEMORY, "the error of LocalAlloc() is returned");
    CHECK(sa == NULL, "no SECURITY_ATTRIBUTES are returned");
    CHECK(g_live == 0, "nothing is left");
    return harness_finish();
}

static int case_built(void)
{
    SECURITY_ATTRIBUTES *sa = stack_garbage();
    ULONG status = CreatePublicAcl(EVENT_MODIFY_STATE, &sa);

    CHECK(status == ERROR_SUCCESS, "the attributes are built");
    CHECK(sa != NULL && sa->nLength == sizeof(SECURITY_ATTRIBUTES), "SECURITY_ATTRIBUTES are returned");
    CHECK(sa && sa->lpSecurityDescriptor != NULL, "with a security descriptor");
    if (sa)
    {
        /* the way CreateNamedEvent() releases the attributes */
        LocalFree(((SECURITY_DESCRIPTOR *)sa->lpSecurityDescriptor)->Dacl);
        LocalFree(sa->lpSecurityDescriptor);
        LocalFree(sa);
    }
    CHECK(g_live == 0 && g_bad_frees == 0, "the caller can free everything and nothing else is left");
    return harness_finish();
}

static const struct harness_case cases[] = {
    { "acl_fails", case_acl_fails },
    { "init_descriptor_fails", case_init_descriptor_fails },
    { "set_dacl_fails", case_set_dacl_fails },
    { "attributes_alloc_fails", case_attributes_alloc_fails },
    { "built", case_built },
};

HARNESS_MAIN(cases)
