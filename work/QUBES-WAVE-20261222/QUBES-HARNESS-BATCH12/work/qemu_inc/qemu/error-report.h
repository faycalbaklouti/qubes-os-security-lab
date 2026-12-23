#pragma once
#include <stdio.h>
#define error_report(fmt, ...) fprintf(stderr, "ERROR: " fmt "\n", ##__VA_ARGS__)
#define warn_report(fmt, ...) fprintf(stderr, "WARN: " fmt "\n", ##__VA_ARGS__)
