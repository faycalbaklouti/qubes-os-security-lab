#include <stdbool.h>
#include <stdio.h>
#include <string.h>

#define MAX_SCREENSAVER_NAMES 10

static bool check_screensaver_match(const char *const screensaver_names[MAX_SCREENSAVER_NAMES], const char *res_name) {
    for (int i = 0; i < MAX_SCREENSAVER_NAMES && screensaver_names[i]; i++) {
        if (strcmp(res_name, screensaver_names[i]) == 0)
            return true;
    }
    return false;
}

int main(void) {
    const char *screensaver_names[MAX_SCREENSAVER_NAMES] = {0};
    int screensaver_name_num = 0;
    if (screensaver_name_num == 0)
        screensaver_names[0] = "xscreensaver";

    bool match_xscreensaver = check_screensaver_match(screensaver_names, "xscreensaver");
    bool match_xfce4 = check_screensaver_match(screensaver_names, "xfce4-screensaver");

    printf("=== Q44-G-0012-03: default screensaver_names check (mirrors xside.c:4922-4923 & 3765-3770) ===\n");
    printf("[DEFAULT] screensaver_names[0]=%s, screensaver_names[1]=%s\n",
           screensaver_names[0], screensaver_names[1] ? screensaver_names[1] : "NULL");
    printf("[MATCH] xscreensaver=%d, xfce4-screensaver=%d\n", match_xscreensaver, match_xfce4);
    printf("RESULT: %s\n", (match_xscreensaver && !match_xfce4) ? "REPRODUCED" : "FAILED");
    return (match_xscreensaver && !match_xfce4) ? 0 : 1;
}
