#include <stdio.h>
#include <libxenvchan.h>

int main(void)
{
    struct libxenvchan *ctrl = libxenvchan_server_init(NULL, 0, "/local/domain/0/data/vchan-test", 65536, 65536);

    printf("libxenvchan_server_init returned %p\n", (void *)ctrl);
    return ctrl ? 2 : 0;
}
