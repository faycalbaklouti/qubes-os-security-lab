#pragma once
#include <stdio.h>
#include "windows.h"

#define LogError(...) (fprintf(stderr, "ERROR: " __VA_ARGS__), fputc('\n', stderr))
#define LogDebug(...) ((void)0)

static inline DWORD win_perror(const char *msg)
{
    fprintf(stderr, "ERROR: %s\n", msg);
    return 1;
}
