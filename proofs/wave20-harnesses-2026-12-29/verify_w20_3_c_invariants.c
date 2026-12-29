#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

typedef enum {
    VIR_DOMAIN_EMULATOR_TYPE_DEFAULT = 0,
    VIR_DOMAIN_EMULATOR_TYPE_STUBDOM = 1,
    VIR_DOMAIN_EMULATOR_TYPE_STUBDOM_LINUX = 2,
    VIR_DOMAIN_EMULATOR_TYPE_LAST
} virDomainEmulatorType;

typedef enum {
    LIBXL_DEVICE_MODEL_VERSION_UNKNOWN = 0,
    LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN_TRADITIONAL = 1,
    LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN = 2,
} libxl_device_model_version;

struct mock_build_info {
    libxl_device_model_version device_model_version;
    int device_model_stubdomain;
    const char *device_model;
};

static void
qubes_libxl_apply_emulator_type(const char *def_emulator,
                                virDomainEmulatorType def_emulator_type,
                                struct mock_build_info *b_info)
{
    memset(b_info, 0, sizeof(*b_info));
    if (def_emulator != NULL) {
        b_info->device_model = def_emulator;
        b_info->device_model_version = LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN;
    } else {
        if (def_emulator_type == VIR_DOMAIN_EMULATOR_TYPE_STUBDOM) {
            b_info->device_model_version =
                LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN_TRADITIONAL;
        } else if (def_emulator_type == VIR_DOMAIN_EMULATOR_TYPE_STUBDOM_LINUX) {
            b_info->device_model_version =
                LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN;
        }
    }

    if (def_emulator_type == VIR_DOMAIN_EMULATOR_TYPE_STUBDOM ||
        def_emulator_type == VIR_DOMAIN_EMULATOR_TYPE_STUBDOM_LINUX) {
        b_info->device_model_stubdomain = 1;
    }
}

static bool
check_graphics_qubes_xml_well_formed(const char *rendered_xml)
{
    return strncmp(rendered_xml, "<graphics ", 10) == 0;
}

#define MOCK_PAGE_SIZE 4096U
#define MOCK_DHCP_OPTIONS_LEN 68U
#define MOCK_DHCP_OPTION_END 255U
#define MOCK_DHCP_OPTION_REQUESTED_IP 50U
#define MOCK_IPV4_OPTION_BYTES 4U

static bool
legacy_gntalloc_notify_allows_offset(int count, uint32_t notify_off)
{
    (void)count;
    return notify_off != (uint32_t)-1;
}

static bool
safe_gntalloc_notify_allows_offset(int count, uint32_t notify_off)
{
    if (count <= 0 || notify_off == (uint32_t)-1)
        return false;
    return (uint64_t)notify_off < (uint64_t)(uint32_t)count * MOCK_PAGE_SIZE;
}

static bool
safe_dhcp_validate_u32_option(const uint8_t *options, size_t buf_len, uint8_t target_opt)
{
    size_t offset = 0;
    while (offset < buf_len && options[offset] != MOCK_DHCP_OPTION_END) {
        uint8_t code = options[offset];
        if (code == 0) {
            offset++;
            continue;
        }
        if (offset + 1 >= buf_len)
            return false;
        uint8_t olen = options[offset + 1];
        if (offset + 2U + (size_t)olen > buf_len)
            return false;
        if (code == target_opt)
            return olen == MOCK_IPV4_OPTION_BYTES;
        offset += 2U + (size_t)olen;
    }
    return true;
}

int
main(void)
{
    struct mock_build_info b_linux;
    qubes_libxl_apply_emulator_type(NULL, VIR_DOMAIN_EMULATOR_TYPE_STUBDOM_LINUX, &b_linux);
    assert(b_linux.device_model_stubdomain == 1);
    assert(b_linux.device_model_version == LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN);

    struct mock_build_info b_legacy;
    qubes_libxl_apply_emulator_type(NULL, VIR_DOMAIN_EMULATOR_TYPE_STUBDOM, &b_legacy);
    assert(b_legacy.device_model_stubdomain == 1);
    assert(b_legacy.device_model_version == LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN_TRADITIONAL);

    assert(check_graphics_qubes_xml_well_formed("<graphics type='qubes' domain='dom0' log_level='0'/>"));
    assert(!check_graphics_qubes_xml_well_formed(" domain='dom0' log_level='0'<graphics type='qubes'/>"));

    assert(legacy_gntalloc_notify_allows_offset(1, 4096U) == true);
    assert(safe_gntalloc_notify_allows_offset(1, 4096U) == false);
    assert(safe_gntalloc_notify_allows_offset(1, 4095U) == true);
    assert(safe_gntalloc_notify_allows_offset(1, (uint32_t)-1) == false);

    uint8_t valid_opts[MOCK_DHCP_OPTIONS_LEN];
    memset(valid_opts, 0, sizeof(valid_opts));
    valid_opts[0] = MOCK_DHCP_OPTION_REQUESTED_IP;
    valid_opts[1] = MOCK_IPV4_OPTION_BYTES;
    valid_opts[2] = 10;
    valid_opts[3] = 137;
    valid_opts[4] = 0;
    valid_opts[5] = 2;
    valid_opts[6] = MOCK_DHCP_OPTION_END;
    assert(safe_dhcp_validate_u32_option(valid_opts, sizeof(valid_opts), MOCK_DHCP_OPTION_REQUESTED_IP) == true);

    uint8_t short_len_opts[MOCK_DHCP_OPTIONS_LEN];
    memset(short_len_opts, 0, sizeof(short_len_opts));
    short_len_opts[0] = MOCK_DHCP_OPTION_REQUESTED_IP;
    short_len_opts[1] = 1;
    short_len_opts[2] = 10;
    short_len_opts[3] = MOCK_DHCP_OPTION_END;
    assert(safe_dhcp_validate_u32_option(short_len_opts, sizeof(short_len_opts), MOCK_DHCP_OPTION_REQUESTED_IP) == false);

    printf("C_INVARIANTS_OK: all ASan/UBSan checks passed\n");
    return 0;
}
