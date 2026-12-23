#ifndef MOCK_DOUBLE_BUFFER_H
#define MOCK_DOUBLE_BUFFER_H
void double_buffer_append(const char *buf, int size);
int double_buffer_datacount(void);
char *double_buffer_data(void);
void double_buffer_substract(int count);
#endif
