#include <stdio.h>
#include <string.h>
#include <stdlib.h>

static void sanitize_name(char * untrusted_s_signed, char *extra_allowed_chars)
{
    unsigned char * untrusted_s;
    for (untrusted_s=(unsigned char*)untrusted_s_signed; *untrusted_s; untrusted_s++) {
        if (*untrusted_s >= 'a' && *untrusted_s <= 'z')
            continue;
        if (*untrusted_s >= 'A' && *untrusted_s <= 'Z')
            continue;
        if (*untrusted_s >= '0' && *untrusted_s <= '9')
            continue;
        if (*untrusted_s == '_' ||
               *untrusted_s == '-' ||
               *untrusted_s == '.')
            continue;
        if (extra_allowed_chars && strchr(extra_allowed_chars, *untrusted_s))
            continue;
        *untrusted_s = '_';
    }
}

int main(void) {
    const char *cases[] = {
        "PATH", "SECRET_TOKEN", "EUID-999", "022", "+22", "0177777",
        "0131094", "a[$(id)]", "1+1", "HOME"
    };
    size_t n = sizeof(cases) / sizeof(cases[0]);
    for (size_t i = 0; i < n; i++) {
        char buf[128];
        snprintf(buf, sizeof(buf), "%s", cases[i]);
        sanitize_name(buf, "+");
        printf("input=%-12s -> sanitized=%-12s unchanged=%s\n",
               cases[i], buf, strcmp(cases[i], buf) == 0 ? "YES" : "NO");
    }
    return 0;
}
