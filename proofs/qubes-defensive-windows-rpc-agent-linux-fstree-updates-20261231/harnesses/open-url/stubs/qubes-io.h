#pragma once
#include <unistd.h>
#include "windows.h"

/* Same contract as QioReadUntilEof() in qubes-windows-utils. */
static inline DWORD QioReadUntilEof(HANDLE file, void *buffer, DWORD size)
{
    DWORD total = 0;
    (void)file;
    while (total < size)
    {
        ssize_t n = read(0, (char *)buffer + total, size - total);
        if (n <= 0)
            break;
        total += (DWORD)n;
    }
    return total;
}
