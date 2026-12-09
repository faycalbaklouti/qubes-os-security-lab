#line 54 "src/xeniface/wmi.c"
#define UTF8MASK2 0x1FFF80
#line 55 "src/xeniface/wmi.c"
#define UTF8MASK3 0x1FF800
#line 56 "src/xeniface/wmi.c"
#define UTF8MASK4 0x1F0000
#line 58 "src/xeniface/wmi.c"
typedef enum _WMI_TYPE {
    WMI_DONE,
    WMI_STRING,
    WMI_BOOLEAN,
    WMI_SINT8,
    WMI_UINT8,
    WMI_SINT16,
    WMI_UINT16,
    WMI_INT32,
    WMI_UINT32,
    WMI_SINT64,
    WMI_UINT64,
    WMI_DATETIME,
    WMI_BUFFER,
    WMI_OFFSET,
    WMI_STRINGOFFSET
} WMI_TYPE;
