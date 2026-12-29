#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define RELEASE_ASSERT(_EXP) do { (void)0; } while (0)

typedef int32_t NTSTATUS;
#define STATUS_SUCCESS ((NTSTATUS)0x00000000)
#define STATUS_UNSUCCESSFUL ((NTSTATUS)0xC0000001)
#define NT_SUCCESS(s) ((s) >= 0)

static int g_revoke_failures_ignored = 0;

static NTSTATUS mock_revoke_busy(void) {
    return STATUS_UNSUCCESSFUL;
}

static void model_granter_put_unpatched(int *page_freed) {
    NTSTATUS status = mock_revoke_busy();
    RELEASE_ASSERT(NT_SUCCESS(status));
    if (!NT_SUCCESS(status)) {
        g_revoke_failures_ignored++;
    }
    *page_freed = 1;
}

static NTSTATUS model_granter_put_patched(int *page_freed) {
    NTSTATUS status = mock_revoke_busy();
    if (!NT_SUCCESS(status)) {
        *page_freed = 0;
        return status;
    }
    *page_freed = 1;
    return STATUS_SUCCESS;
}

#define PAGE_SIZE_BYTES 4096

static void test_bounce_cache_isolation(void) {
    uint8_t shared_bounce[PAGE_SIZE_BYTES];
    uint8_t isolated_bounce[PAGE_SIZE_BYTES];

    memset(shared_bounce, 0xA5, PAGE_SIZE_BYTES);
    int stale_bytes = 0;
    for (size_t i = 0; i < PAGE_SIZE_BYTES; i++) {
        if (shared_bounce[i] != 0) stale_bytes++;
    }
    assert(stale_bytes == PAGE_SIZE_BYTES);

    memset(isolated_bounce, 0xA5, PAGE_SIZE_BYTES);
    memset(isolated_bounce, 0, PAGE_SIZE_BYTES);
    for (size_t i = 0; i < PAGE_SIZE_BYTES; i++) {
        assert(isolated_bounce[i] == 0);
    }
}

#define WIN32_FAILED(hr) (((int32_t)(hr)) < 0)
#define WIN32_ERROR_NO_UNICODE_TRANSLATION 1113u

static void test_failed_macro_on_win32_dword(void) {
    uint32_t err = WIN32_ERROR_NO_UNICODE_TRANSLATION;
    assert(WIN32_FAILED(err) == 0);
    assert(err != 0);
}

static void test_bool_negative_check(void) {
    int status_false = 0;
    int status_true = 1;
    assert(!(status_false < 0));
    assert(!(status_true < 0));
}

static int bit_set(const uint8_t *keys, int num) {
    return (keys[num / 8] >> (num % 8)) & 1;
}

static void test_keymap_notify_bit_lookup(void) {
    uint8_t remote_keys[32];
    memset(remote_keys, 0, sizeof(remote_keys));
    int modifier_keys[] = {50, 37, 64, 62, 105, 108, 133, 134, 135, 0};
    remote_keys[50 / 8] |= (uint8_t)(1u << (50 % 8));
    assert(bit_set(remote_keys, 0) == 0);
    assert(bit_set(remote_keys, modifier_keys[0]) == 1);
}

static int xutftowcsn_invariant_check(const unsigned char *utf, size_t len) {
    size_t upos = 0;
    while (upos < len) {
        int c = utf[upos++];
        if (c == 0) break;
        if (c < 0x80) {
            if (c == ':') c = '_';
            else if (c == '/') c = '\\';
            if (c == ':' || c == '/') return 0;
        } else if (c >= 0xc2 && c < 0xe0 && upos < len && (utf[upos] & 0xc0) == 0x80) {
            int cp = ((c & 0x1f) << 6) | (utf[upos++] & 0x3f);
            if (cp < 0x80) return 0;
        } else if (c >= 0xe0 && c < 0xf0 && upos + 1 < len &&
                   !(c == 0xe0 && utf[upos] < 0xa0) &&
                   (utf[upos] & 0xc0) == 0x80 && (utf[upos + 1] & 0xc0) == 0x80) {
            int b1 = utf[upos++] & 0x3f;
            int b2 = utf[upos++] & 0x3f;
            int cp = ((c & 0x0f) << 12) | (b1 << 6) | b2;
            if (cp < 0x800) return 0;
        }
    }
    return 1;
}

int main(void) {
    int freed = 0;
    model_granter_put_unpatched(&freed);
    assert(freed == 1 && g_revoke_failures_ignored == 1);

    freed = -1;
    assert(model_granter_put_patched(&freed) == STATUS_UNSUCCESSFUL);
    assert(freed == 0);

    test_bounce_cache_isolation();
    test_failed_macro_on_win32_dword();
    test_bool_negative_check();
    test_keymap_notify_bit_lookup();

    const unsigned char sample_paths[][16] = {
        "a/b:c",
        {0xc0, 0xba, 0x00},
        {0xe0, 0x80, 0xaf, 0x00}
    };
    for (size_t i = 0; i < 3; i++) {
        assert(xutftowcsn_invariant_check(sample_paths[i], sizeof(sample_paths[i])) == 1);
    }

    printf("ALL_C_INVARIANTS_OK\n");
    return 0;
}
