#include <stdio.h>
#include <stdint.h>
#include <stdbool.h>
#include "pure.h"
int main(void) {
    const char *names[] = {"Q4 Report", "Q4%20Report", "invoice final.pdf", "invoice%20final.pdf", "contract.pdf"};
    for (size_t i = 0; i < sizeof(names)/sizeof(names[0]); i++) {
        bool ok = qubes_pure_string_safe_for_display(names[i], 0);
        printf("qubes_pure_string_safe_for_display(\"%s\") = %s\n", names[i], ok ? "TRUE" : "FALSE");
    }
    return 0;
}
