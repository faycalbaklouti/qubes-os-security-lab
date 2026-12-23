#pragma once
#include <stdbool.h>
typedef enum RunState { RUN_STATE_RUNNING = 0, RUN_STATE_INMIGRATE = 1 } RunState;
bool runstate_check(RunState state);
