#include <stdio.h>
#include <string.h>

#line 3365 "<lanes>/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c"
static int validate_utf8_char(unsigned char *untrusted_c) {
    int tails_count = 0;
    int total_size = 0;
    /* it is safe to access byte pointed by the parameter and the next one
     * (which can be terminating NULL), but every next byte can access only if
     * neither of previous bytes was NULL
     */

    /* According to http://www.ietf.org/rfc/rfc3629.txt:
     *   UTF8-char   = UTF8-1 / UTF8-2 / UTF8-3 / UTF8-4
     *   UTF8-1      = %x00-7F
     *   UTF8-2      = %xC2-DF UTF8-tail
     *   UTF8-3      = %xE0 %xA0-BF UTF8-tail / %xE1-EC 2( UTF8-tail ) /
     *                 %xED %x80-9F UTF8-tail / %xEE-EF 2( UTF8-tail )
     *   UTF8-4      = %xF0 %x90-BF 2( UTF8-tail ) / %xF1-F3 3( UTF8-tail ) /
     *                 %xF4 %x80-8F 2( UTF8-tail )
     *   UTF8-tail   = %x80-BF
     */

    if (*untrusted_c <= 0x7F) {
        return 1;
    } else if (*untrusted_c >= 0xC2 && *untrusted_c <= 0xDF) {
        total_size = 2;
        tails_count = 1;
    } else switch (*untrusted_c) {
        case 0xE0:
            untrusted_c++;
            total_size = 3;
            if (*untrusted_c >= 0xA0 && *untrusted_c <= 0xBF)
                tails_count = 1;
            else
                return 0;
            break;
        case 0xE1: case 0xE2: case 0xE3: case 0xE4:
        case 0xE5: case 0xE6: case 0xE7: case 0xE8:
        case 0xE9: case 0xEA: case 0xEB: case 0xEC:
            /* 0xED */
        case 0xEE:
        case 0xEF:
            total_size = 3;
            tails_count = 2;
            break;
        case 0xED:
            untrusted_c++;
            total_size = 3;
            if (*untrusted_c >= 0x80 && *untrusted_c <= 0x9F)
                tails_count = 1;
            else
                return 0;
            break;
        case 0xF0:
            untrusted_c++;
            total_size = 4;
            if (*untrusted_c >= 0x90 && *untrusted_c <= 0xBF)
                tails_count = 2;
            else
                return 0;
            break;
        case 0xF1:
        case 0xF2:
        case 0xF3:
            total_size = 4;
            tails_count = 3;
            break;
        case 0xF4:
            untrusted_c++;
            if (*untrusted_c >= 0x80 && *untrusted_c <= 0x8F)
                tails_count = 2;
            else
                return 0;
            break;
        default:
            return 0;
    }

    while (tails_count-- > 0) {
        untrusted_c++;
        if (!(*untrusted_c >= 0x80 && *untrusted_c <= 0xBF))
            return 0;
    }
    return total_size;
}

/* replace non-printable characters with '_'
 * given string must be NULL terminated already */
static void sanitize_string_from_vm(unsigned char *untrusted_s, int allow_utf8)
{
    int utf8_ret;
    for (; *untrusted_s; untrusted_s++) {
        // allow only non-control ASCII chars
        if (*untrusted_s >= 0x20 && *untrusted_s <= 0x7E)
            continue;
        if (allow_utf8 && *untrusted_s >= 0x80) {
            utf8_ret = validate_utf8_char(untrusted_s);
            if (utf8_ret > 0) {
                /* loop will do one additional increment */
                untrusted_s += utf8_ret - 1;
                continue;
            }
        }
        *untrusted_s = '_';
    }
}


static void show_bytes(const char *label, const unsigned char *in, size_t len) {
    unsigned char buf[128];
    memcpy(buf, in, len);
    buf[len] = 0;
    int r_first = validate_utf8_char(buf);
    sanitize_string_from_vm(buf, 1);
    printf("[%s] validate_utf8_char(first)=%d | in_hex=", label, r_first);
    for (size_t i = 0; i < len; i++) printf("%02X", in[i]);
    printf(" -> out_hex=");
    for (size_t i = 0; buf[i]; i++) printf("%02X", buf[i]);
    printf(" (unchanged=%s)\n", (memcmp(in, buf, len) == 0) ? "YES" : "NO");
}

int main(void) {
    printf("=== Q44-G-0010-05: validate_utf8_char / sanitize_string_from_vm (allow_utf8=1) ===\n");
    /* 1. C1 control U+009B (CSI: C2 9B) and U+009D (OSC: C2 9D) */
    const unsigned char c1_csi[] = { 0xC2, 0x9B, '3', '1', 'm' };
    show_bytes("C1 CSI U+009B", c1_csi, sizeof(c1_csi));
    const unsigned char c1_osc[] = { 0xC2, 0x9D, '0', ';', 'X', 0xC2, 0x9C };
    show_bytes("C1 OSC U+009D..ST U+009C", c1_osc, sizeof(c1_osc));
    /* 2. Bidi override U+202E (RLO: E2 80 AE) and isolate U+2067 (RLI: E2 81 A7) */
    const unsigned char bidi_rlo[] = { 0xE2, 0x80, 0xAE, ']', 't', 'l', 'u', 'a', 'v', '[' };
    show_bytes("Bidi RLO U+202E", bidi_rlo, sizeof(bidi_rlo));
    const unsigned char bidi_rli[] = { 0xE2, 0x81, 0xA7, 'A' };
    show_bytes("Bidi RLI U+2067", bidi_rli, sizeof(bidi_rli));
    /* 3. Valid 4-byte UTF-8 starting with 0xF4: U+100000 (F4 80 80 80) and U+10FFFF (F4 8F BF BF) */
    const unsigned char f4_min[] = { 0xF4, 0x80, 0x80, 0x80 };
    show_bytes("Valid 0xF4 U+100000 (missing total_size=4)", f4_min, sizeof(f4_min));
    const unsigned char f4_max[] = { 0xF4, 0x8F, 0xBF, 0xBF };
    show_bytes("Valid 0xF4 U+10FFFF (missing total_size=4)", f4_max, sizeof(f4_max));
    /* 4. Valid 4-byte UTF-8 starting with 0xF0: U+1F512 lock emoji (F0 9F 94 92) as control */
    const unsigned char f0_ok[] = { 0xF0, 0x9F, 0x94, 0x92 };
    show_bytes("Control valid 0xF0 U+1F512", f0_ok, sizeof(f0_ok));
    /* 5. C0 ESC (0x1B) as control - should be replaced with '_' */
    const unsigned char c0_esc[] = { 0x1B, '[', '3', '1', 'm' };
    show_bytes("Control C0 ESC 0x1B", c0_esc, sizeof(c0_esc));
    return 0;
}
