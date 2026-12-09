#line 106 "src/xeniface/wmi.c"
static FORCEINLINE PVOID
WmiAllocate(
    IN  ULONG   Length
    )
{
    // Zeroes the allocation
    return __AllocatePoolWithTag(NonPagedPool, Length, WMI_POOL_TAG);
}

#line 115 "src/xeniface/wmi.c"
static FORCEINLINE VOID
WmiFree(
    IN  PVOID   Buffer
    )
{
    __FreePoolWithTag(Buffer, WMI_POOL_TAG);
}

#line 126 "src/xeniface/wmi.c"
static USHORT
Utf32FromUtf16(
    OUT PULONG          utf32,
    IN  const WCHAR*    utf16
    )
{
    ULONG               w;
    ULONG               u;
    ULONG               xa;
    ULONG               xb;
    ULONG               x;

    if (((utf16[0]) & 0xFC00) == 0xD800) {
        w = ((utf16[0]) & 0X03FF) >> 6;
        u = w + 1;
        xa = utf16[0] & 0x3F;
        xb = utf16[1] & 0x03FF;
        x = (xa << 10) | xb;
        *utf32 = (u << 16) + x;
        return 2;
    } else {
        *utf32 = *utf16;
        return 1;
    }
}

#line 152 "src/xeniface/wmi.c"
static USHORT
Utf32FromUtf8(
    OUT PULONG      utf32,
    IN  const CHAR* utf8
    )
{
    ULONG           y;
    ULONG           x;
    ULONG           z;
    ULONG           ua;
    ULONG           ub;
    ULONG           u;

    if ((utf8[0] & 0x80) == 0) {
        *utf32 = utf8[0];
        return 1;
    } else if ((utf8[0] & 0xE0) == 0xC0) {
        y = utf8[0] & 0x1F;
        x = utf8[1] & 0x3F;
        *utf32 = (y << 6) | x;
        return 2;
    } else if ((utf8[0] & 0xF0) == 0xE0) {
        z = utf8[0] & 0x0F;
        y = utf8[1] & 0x3F;
        x = utf8[2] & 0x3F;
        *utf32 = (z << 12) | (y << 6) | x;
       return 3;
    } else {
        ua = utf8[0] & 0x7;
        ub = (utf8[1] & 0x30) >> 4;
        u = (ua << 2) | ub;
        z = utf8[1] & 0x0f;
        y = utf8[2] & 0x3f;
        x = utf8[3] & 0x3f;
        *utf32 = (u << 16) | (z << 12) | (y << 6) | x;
        return 4;
    }
}

#line 191 "src/xeniface/wmi.c"
static USHORT
Utf16FromUtf32(
    OUT PWCHAR  utf16,
    IN  ULONG   utf32
    )
{
    WCHAR       u;
    WCHAR       w;
    WCHAR       x;

    if ((utf32 > 0xFFFF)) {
        u = (utf32 & 0x1F0000) >> 16;
        w = u - 1;
        x = utf32 & 0xFFFF;
        utf16[0] = 0xD800 | (w << 6) | (x >> 10);
        utf16[1] = 0xDC00 | (x & 0x3F);
        return 2;
    } else {
        utf16[0] = utf32 & 0xFFFF;
        return 1;
    }
}

#line 214 "src/xeniface/wmi.c"
static USHORT
CountUtf8FromUtf32(
    IN  ULONG   utf32
    )
{
    if (utf32 & UTF8MASK4)
        return 4;
    if (utf32 & UTF8MASK3)
        return 3;
    if (utf32 & UTF8MASK2)
        return 2;
    return 1;
}

#line 228 "src/xeniface/wmi.c"
static USHORT
CountUtf16FromUtf32(
    IN  ULONG   utf32
    )
{
    if (utf32 & 0xFF0000)
        return 2;
    return 1;
}

#line 238 "src/xeniface/wmi.c"
static USHORT
Utf8FromUtf32(
    OUT PCHAR   dest,
    IN  ULONG   utf32
    )
{
    CHAR        u;
    CHAR        y;
    CHAR        x;
    CHAR        z;

    if (utf32 & UTF8MASK4) {
        x = utf32 & 0x3f;
        y = (utf32 >> 6) & 0x3f;
        z = (utf32 >> 12) & 0xf;
        u = (utf32 >> 16) & 0x1f;
        dest[0] = 0xf0 | u >> 2;
        dest[1] = 0x80 | (u & 0x3) << 4 | z;
        dest[2] = 0x80 | y;
        dest[3] = 0x80 | x;
        return 4;
    } else if (utf32 & UTF8MASK3) {
        x = utf32 & 0x3f;
        y = (utf32 >> 6) & 0x3f;
        z = (utf32 >> 12) & 0xf;
        dest[0] = 0xe0 | z;
        dest[1] = 0x80 | y;
        dest[2] = 0x80 | x;
        return 3;
    } else if (utf32 & UTF8MASK2) {
        x = utf32 & 0x3f;
        y = (utf32 >> 6) & 0x3f;
        dest[0] = 0xc0 | y;
        dest[1] = 0x80 | x;
        return 2;
    } else {
        x = utf32 & 0x7f;
        dest[0] = x;
        return 1;
    }
}

#line 297 "src/xeniface/wmi.c"
static USHORT
CountBytesUtf16FromUtf8(
    IN  const CHAR*     utf8
    )
{
    ULONG               utf32;
    int                 i = 0;
    USHORT              bytecount = 0;

    while (utf8[i] !=0) {
        i += Utf32FromUtf8(&utf32, &utf8[i]);
        bytecount += CountUtf16FromUtf32(utf32);
    }

    return bytecount * sizeof(WCHAR);
}

#line 314 "src/xeniface/wmi.c"
static VOID
GetUnicodeString(
    OUT PUNICODE_STRING unicode,
    IN  USHORT          maxlength,
    IN  LPWSTR          location
    )
{
    USHORT              i;
    USHORT              length = 0;

    unicode->MaximumLength = maxlength;
    unicode->Buffer = location;
    // No appropriate function to determine the length of a possibly null
    // terminated string within a fixed sized buffer exists.
    for (i = 0; (i * sizeof(WCHAR)) < maxlength; i++) {
        if (location[i] != L'\0')
            length += sizeof(WCHAR);
        else
            break;
    }
    unicode->Length = length;
}

#line 350 "src/xeniface/wmi.c"
static NTSTATUS
GetUTF8String(
    OUT POEM_STRING     utf8,
    IN  USHORT          bufsize,
    IN  LPWSTR          ustring
    )
{
    ULONG               utf32;
    ULONG               bytecount = 0;
    USHORT              i = 0;

    utf8->Length = 0;
    utf8->MaximumLength = 0;
    utf8->Buffer = NULL;

    while (i < bufsize / sizeof(WCHAR)) {
        // a surrogate pair must not extend past the end of the string
        if ((ustring[i] & 0xFC00) == 0xD800 &&
            (ULONG)i + 1 >= bufsize / sizeof(WCHAR))
            return STATUS_INVALID_PARAMETER;

        i += Utf32FromUtf16(&utf32, &ustring[i]);
        bytecount += CountUtf8FromUtf32(utf32);
    }

    // the lengths of an OEM_STRING are USHORTs
    if (bytecount + sizeof(WCHAR) > MAXUSHORT)
        return STATUS_INVALID_PARAMETER;

    utf8->Buffer = WmiAllocate(bytecount + sizeof(WCHAR));
    if (utf8->Buffer == NULL)
        return STATUS_INSUFFICIENT_RESOURCES;

    utf8->Length = (USHORT)bytecount;
    utf8->MaximumLength = (USHORT)(bytecount + sizeof(WCHAR));

    bytecount = 0;
    i = 0;
    while (i < bufsize / sizeof(WCHAR)) {
        i += Utf32FromUtf16(&utf32, &ustring[i]);
        bytecount += Utf8FromUtf32(&(utf8->Buffer[bytecount]), utf32);
    }

    return STATUS_SUCCESS;
}

#line 396 "src/xeniface/wmi.c"
static FORCEINLINE VOID
FreeUTF8String(
    IN  POEM_STRING utf8
    )
{
    if (utf8->Buffer)
        WmiFree(utf8->Buffer);
    utf8->Buffer = NULL;
    utf8->Length = 0;
    utf8->MaximumLength = 0;
}

#line 408 "src/xeniface/wmi.c"
static NTSTATUS
GetCountedUTF8String(
    OUT POEM_STRING     utf8,
    IN  PUCHAR          location
    )
{
    USHORT bufsize = *(USHORT*)location;
    LPWSTR ustring = (LPWSTR)(location + sizeof(USHORT));
    return GetUTF8String(utf8, bufsize, ustring);
}

#line 419 "src/xeniface/wmi.c"
static VOID
GetCountedUnicodeString(
    OUT PUNICODE_STRING unicode,
    IN  PUCHAR          location
    )
{
    USHORT bufsize = *(USHORT*)location;
    LPWSTR ustring = (LPWSTR)(location + sizeof(USHORT));
    GetUnicodeString(unicode, bufsize, ustring);
}

#line 441 "src/xeniface/wmi.c"
static FORCEINLINE size_t
GetCountedUtf8Size(
    IN  const CHAR* utf8
    )
{
    return sizeof(USHORT) + CountBytesUtf16FromUtf8(utf8);
}

#line 457 "src/xeniface/wmi.c"
static VOID
WriteCountedUnicodeString(
    IN  PCUNICODE_STRING    ustr,
    IN  PUCHAR              location
    )
{
    *((USHORT*)location) = ustr->Length;
    RtlCopyMemory(location + sizeof(USHORT),
                  ustr->Buffer,
                  ustr->Length);
}

#line 469 "src/xeniface/wmi.c"
static NTSTATUS
WriteCountedUTF8String(
    IN  const CHAR*     string,
    IN  PUCHAR          location
    )
{
    UNICODE_STRING      unicode;
    USHORT              i;
    USHORT              b;
    USHORT              bytesize;
    ULONG               utf32;
    PWCHAR              buffer;

    bytesize = CountBytesUtf16FromUtf8(string);
    buffer = WmiAllocate(bytesize + sizeof(WCHAR));
    if (buffer == NULL)
        return STATUS_INSUFFICIENT_RESOURCES;

    i = 0;
    b = 0;
    while (string[i] != 0) {
        i += Utf32FromUtf8(&utf32, &string[i]);
        b += Utf16FromUtf32(&buffer[b], utf32);
    }

    RtlInitUnicodeString(&unicode, buffer);
    WriteCountedUnicodeString(&unicode, location);
    WmiFree(buffer);

    return STATUS_SUCCESS;
}

#line 670 "src/xeniface/wmi.c"
static int
AccessWmiBuffer(
    IN  PUCHAR  Buffer,
    IN  int     readbuffer,
    OUT ULONG*  RequiredSize,
    IN  size_t  BufferSize,
    ...
    )
{
    va_list     vl;
    ULONG_PTR   offset;
    ULONG_PTR   offby;
    PUCHAR      position = Buffer;
    PUCHAR      endbuffer = Buffer + BufferSize;
    int         overflow = 0;

    va_start(vl, BufferSize);
    for (;;) {
        WMI_TYPE type = va_arg(vl, WMI_TYPE);
        if (type == WMI_DONE)
            break;

#define WMITYPECASE(_wmitype, _type, _align)            \
        case _wmitype: {                                \
            _type** val;                                \
            offby = ((ULONG_PTR)position) % (_align);   \
            offset = ((_align) - offby) % (_align);     \
            position += offset;                         \
            if (position + sizeof(_type) > endbuffer)   \
                overflow = TRUE;                        \
            val = va_arg(vl, _type**);                  \
            *val = NULL;                                \
            if (!overflow)                              \
                *val = (_type *)position;               \
            position += sizeof(_type);                  \
        } break

        switch (type) {
        WMITYPECASE(WMI_BOOLEAN, UCHAR, 1);
        WMITYPECASE(WMI_SINT8, CHAR, 1);
        WMITYPECASE(WMI_UINT8, UCHAR, 1);
        WMITYPECASE(WMI_SINT16, SHORT, 2);
        WMITYPECASE(WMI_UINT16, USHORT, 2);
        WMITYPECASE(WMI_INT32, LONG, 4);
        WMITYPECASE(WMI_UINT32, ULONG, 4);
        WMITYPECASE(WMI_SINT64, LONGLONG, 8);
        WMITYPECASE(WMI_UINT64, ULONGLONG, 8);

        case WMI_STRING: {
            UCHAR** countstr;
            ULONG   strsize;
            offset = (2 - ((ULONG_PTR)position % 2)) % 2;
            position += offset;
            if (position + sizeof(USHORT) > endbuffer)
                overflow = TRUE;
            if (readbuffer) {
                if (!overflow)
                    strsize = *(USHORT*)position;
                else
                    strsize = 0;
                strsize += sizeof(USHORT);
            } else {
                strsize = va_arg(vl, USHORT);
            }
            if (position + strsize > endbuffer)
                overflow = TRUE;
            countstr = va_arg(vl, UCHAR**);
            *countstr = NULL;
            if (!overflow)
                *countstr = position;
            position += strsize;
        } break;

        case WMI_BUFFER: {
            ULONG   size = va_arg(vl, ULONG);
            UCHAR** buffer;
            if (position + size > endbuffer)
                overflow = TRUE;
            buffer = va_arg(vl, UCHAR**);
            *buffer = NULL;
            if (!overflow)
                *buffer = position;
            position += size;
        } break;

        case WMI_OFFSET: {
            ULONG   inpos = va_arg(vl, ULONG);
            UCHAR*  bufferpos = Buffer + inpos;
            ULONG   insize = va_arg(vl, ULONG);
            UCHAR** writebuf = va_arg(vl, UCHAR**);
            *writebuf = NULL;
            if (bufferpos + insize > endbuffer)
                overflow = TRUE;
            else
                *writebuf = bufferpos;
            // Only update position if it extends
            // the required size of the buffer
            if (bufferpos + insize > position)
                position = bufferpos + insize;
        } break;

        case WMI_STRINGOFFSET: {
            UCHAR** countstr;
            ULONG   strsize;
            ULONG   inpos = va_arg(vl, ULONG);
            UCHAR*  bufferpos = Buffer + inpos;
            if (bufferpos + sizeof(USHORT) > endbuffer)
                overflow = TRUE;
            if (readbuffer) {
                if (!overflow)
                    strsize = *(USHORT*)bufferpos;
                else
                    strsize = 0;
                strsize += sizeof(USHORT);
            } else {
                strsize = va_arg(vl, USHORT);
            }
            if (bufferpos + strsize > endbuffer)
                overflow = TRUE;
            countstr = va_arg(vl, UCHAR**);
            *countstr = NULL;
            if (!overflow)
                *countstr = bufferpos;
            if (bufferpos + strsize > position)
                position = bufferpos + strsize;
        } break;

        case WMI_DATETIME: {
            LPWSTR* val;
            offset = (2 - ((ULONG_PTR)position % 2)) % 2;
            position += offset;
            if (position + sizeof(WCHAR) * 25 > endbuffer)
                overflow = TRUE;
            val = va_arg(vl, LPWSTR*);
            *val = NULL;
            if (!overflow)
                *val = (LPWSTR)position;
            position += sizeof(WCHAR) * 25;
        } break;

        default:
            return FALSE;
        }
    }

    *RequiredSize = (ULONG)(position - Buffer);
    va_end(vl);
    if (overflow)
        return FALSE;
    return TRUE;
}

#line 1368 "src/xeniface/wmi.c"
static NTSTATUS
NodeTooSmall(
    IN  UCHAR*      Buffer,
    IN  ULONG       BufferSize,
    IN  ULONG       Needed,
    OUT ULONG_PTR*  BytesWritten
    )
{
    WNODE_TOO_SMALL*    node;
    ULONG               RequiredSize;

    if (!AccessWmiBuffer(Buffer, FALSE, &RequiredSize, BufferSize,
                         WMI_BUFFER, sizeof(WNODE_TOO_SMALL), &node,
                         WMI_DONE)) {
        *BytesWritten = RequiredSize;
        return STATUS_BUFFER_TOO_SMALL;
    }

    node->WnodeHeader.BufferSize = sizeof(WNODE_TOO_SMALL);
    KeQuerySystemTime(&node->WnodeHeader.TimeStamp);
    node->WnodeHeader.Flags = WNODE_FLAG_TOO_SMALL;
    node->SizeNeeded = Needed;

    *BytesWritten = sizeof(WNODE_TOO_SMALL);
    return STATUS_SUCCESS;
}

#line 2310 "src/xeniface/wmi.c"
static NTSTATUS
SessionExecuteGetValue(
    IN  PXENIFACE_FDO   Fdo,
    IN  PUNICODE_STRING instance,
    IN  UCHAR*          InBuffer,
    IN  ULONG           InBufferSize,
    IN  UCHAR*          OutBuffer,
    IN  ULONG           OutBufferSize,
    OUT ULONG_PTR*      BytesWritten
    )
{
    NTSTATUS            status;
    OEM_STRING          path;
    UCHAR*              uloc;
    char*               value;
    UCHAR*              valuepos;
    char*               tmppath;
    ULONG               RequiredSize;
    PXENSTORE_SESSION   session;

    *BytesWritten = 0;
    status = STATUS_INVALID_DEVICE_REQUEST;
    if (!AccessWmiBuffer(InBuffer, TRUE, &RequiredSize, InBufferSize,
                         WMI_STRING, &uloc,
                         WMI_DONE))
        goto fail1;

    status = STATUS_INSUFFICIENT_RESOURCES;
    if (!Fdo->InterfacesAcquired)
        goto fail2;

    status = GetCountedUTF8String(&path, uloc);
    if (!NT_SUCCESS(status))
        goto fail3;

    status = STATUS_INSUFFICIENT_RESOURCES;
    tmppath = WmiAllocate(path.Length + 1);
    if (tmppath == NULL)
        goto fail4;

    RtlCopyBytes(tmppath, path.Buffer, path.Length);

    status = STATUS_WMI_INSTANCE_NOT_FOUND;
    session = FindSessionByInstanceAndLock(Fdo, instance);
    if (session == NULL)
        goto fail5;

    status = XENBUS_STORE(Read, &Fdo->StoreInterface, session->Transaction, NULL, tmppath, &value);
    ReleaseMutex(&Fdo->SessionLock);

    if (!NT_SUCCESS(status))
        goto fail6;

    status = STATUS_BUFFER_TOO_SMALL;
    if (!AccessWmiBuffer(OutBuffer, FALSE, &RequiredSize, OutBufferSize,
                         WMI_STRING, GetCountedUtf8Size(value), &valuepos,
                         WMI_DONE))
        goto fail7;

    WriteCountedUTF8String(value, valuepos);

    XENBUS_STORE(Free, &Fdo->StoreInterface, value);
    WmiFree(tmppath);
    FreeUTF8String(&path);

    *BytesWritten = RequiredSize;
    return STATUS_SUCCESS;

fail7:
    XENBUS_STORE(Free, &Fdo->StoreInterface, value);
    *BytesWritten = RequiredSize;
fail6:
fail5:
    WmiFree(tmppath);
fail4:
    FreeUTF8String(&path);
fail3:
fail2:
fail1:
    return status;
}

#line 2449 "src/xeniface/wmi.c"
static NTSTATUS
SessionExecuteMethod(
    IN  PXENIFACE_FDO   Fdo,
    IN  UCHAR*          Buffer,
    IN  ULONG           BufferSize,
    OUT ULONG_PTR*      BytesWritten
    )
{
    ULONG               RequiredSize;
    WNODE_METHOD_ITEM*  Method;
    UCHAR*              InBuffer;
    NTSTATUS            status;
    UNICODE_STRING      instance;
    UCHAR*              InstStr;

    if (!AccessWmiBuffer(Buffer, TRUE, &RequiredSize, BufferSize,
                         WMI_BUFFER, sizeof(WNODE_METHOD_ITEM), &Method,
                         WMI_DONE))
        return STATUS_INVALID_DEVICE_REQUEST;

    if (!AccessWmiBuffer(Buffer, TRUE, &RequiredSize, BufferSize,
                         WMI_BUFFER, sizeof(WNODE_METHOD_ITEM), &Method,
                         WMI_STRINGOFFSET, Method->OffsetInstanceName, &InstStr,
                         WMI_DONE))
        return STATUS_INVALID_DEVICE_REQUEST;

    // the data block must lie within the buffer
    if (Method->DataBlockOffset > BufferSize ||
        Method->SizeDataBlock > BufferSize - Method->DataBlockOffset)
        return STATUS_INVALID_DEVICE_REQUEST;

    InBuffer = Buffer + Method->DataBlockOffset;

    GetCountedUnicodeString(&instance, InstStr);

    switch (Method->MethodId) {
    case GetValue:
        status = SessionExecuteGetValue(Fdo,
                                        &instance,
                                        InBuffer,
                                        Method->SizeDataBlock,
                                        Buffer + Method->DataBlockOffset,
                                        BufferSize - Method->DataBlockOffset,
                                        BytesWritten);
        break;
    case SetValue:
        status = SessionExecuteSetValue(Fdo,
                                        &instance,
                                        InBuffer,
                                        Method->SizeDataBlock,
                                        Buffer + Method->DataBlockOffset,
                                        BufferSize - Method->DataBlockOffset,
                                        BytesWritten);
        break;
    case GetChildren:
        status = SessionExecuteGetChildren(Fdo,
                                           &instance,
                                           InBuffer,
                                           Method->SizeDataBlock,
                                           Buffer + Method->DataBlockOffset,
                                           BufferSize - Method->DataBlockOffset,
                                           BytesWritten);
        break;
    case SetWatch:
        status = SessionExecuteSetWatch(Fdo,
                                        &instance,
                                        InBuffer, Method->SizeDataBlock,
                                        Buffer + Method->DataBlockOffset,
                                        BufferSize - Method->DataBlockOffset,
                                        BytesWritten);
        break;
    case EndSession:
        status = SessionExecuteEndSession(Fdo,
                                          &instance,
                                          InBuffer,
                                          Method->SizeDataBlock,
                                          Buffer + Method->DataBlockOffset,
                                          BufferSize - Method->DataBlockOffset,
                                          BytesWritten);
        break;
    case RemoveWatch:
        status = SessionExecuteRemoveWatch(Fdo,
                                           &instance,
                                           InBuffer,
                                           Method->SizeDataBlock,
                                           Buffer + Method->DataBlockOffset,
                                           BufferSize - Method->DataBlockOffset,
                                           BytesWritten);
        break;
    case RemoveValue:
        status = SessionExecuteRemoveValue(Fdo,
                                           &instance,
                                           InBuffer,
                                           Method->SizeDataBlock,
                                           Buffer + Method->DataBlockOffset,
                                           BufferSize - Method->DataBlockOffset,
                                           BytesWritten);
        break;
    case Log:
        status = SessionExecuteLog(Fdo,
                                   &instance,
                                   InBuffer,
                                   Method->SizeDataBlock,
                                   Buffer + Method->DataBlockOffset,
                                   BufferSize - Method->DataBlockOffset,
                                   BytesWritten);
        break;
    case StartTransaction:
        status = SessionExecuteStartTransaction(Fdo,
                                                &instance,
                                                InBuffer,
                                                Method->SizeDataBlock,
                                                Buffer + Method->DataBlockOffset,
                                                BufferSize - Method->DataBlockOffset,
                                                BytesWritten);
        break;
    case CommitTransaction:
        status = SessionExecuteCommitTransaction(Fdo,
                                                 &instance,
                                                 InBuffer,
                                                 Method->SizeDataBlock,
                                                 Buffer + Method->DataBlockOffset,
                                                 BufferSize - Method->DataBlockOffset,
                                                 BytesWritten);
        break;
    case AbortTransaction:
        status = SessionExecuteAbortTransaction(Fdo,
                                                &instance,
                                                InBuffer,
                                                Method->SizeDataBlock,
                                                Buffer + Method->DataBlockOffset,
                                                BufferSize - Method->DataBlockOffset,
                                                BytesWritten);
        break;
    case GetFirstChild:
        status = SessionExecuteGetFirstChild(Fdo,
                                             &instance,
                                             InBuffer,
                                             Method->SizeDataBlock,
                                             Buffer + Method->DataBlockOffset,
                                             BufferSize - Method->DataBlockOffset,
                                             BytesWritten);
        break;
    case GetNextSibling:
        status = SessionExecuteGetNextSibling(Fdo,
                                              &instance,
                                              InBuffer,
                                              Method->SizeDataBlock,
                                              Buffer + Method->DataBlockOffset,
                                              BufferSize - Method->DataBlockOffset,
                                              BytesWritten);
        break;
    default:
        Info("DRV: Unknown WMI method %d\n", Method->MethodId);
        return STATUS_WMI_ITEMID_NOT_FOUND;
    }

    Method->SizeDataBlock = (ULONG)*BytesWritten;
    *BytesWritten += Method->DataBlockOffset;
    if (status == STATUS_BUFFER_TOO_SMALL)
        return NodeTooSmall(Buffer, BufferSize, (ULONG)*BytesWritten, BytesWritten);

    Method->WnodeHeader.BufferSize = (ULONG)*BytesWritten;
    return status;
}

#line 2615 "src/xeniface/wmi.c"
static NTSTATUS
BaseExecuteMethod(
    IN  PXENIFACE_FDO       Fdo,
    IN  UCHAR*              Buffer,
    IN  ULONG               BufferSize,
    OUT ULONG_PTR*          BytesWritten
    )
{
    ULONG                   RequiredSize;
    WNODE_METHOD_ITEM*      Method;
    UCHAR*                  InBuffer;
    NTSTATUS                status;

    if (!AccessWmiBuffer(Buffer, TRUE, &RequiredSize, BufferSize,
                         WMI_BUFFER, sizeof(WNODE_METHOD_ITEM), &Method,
                         WMI_DONE))
        return STATUS_INVALID_DEVICE_REQUEST;

    // the data block must lie within the buffer
    if (Method->DataBlockOffset > BufferSize ||
        Method->SizeDataBlock > BufferSize - Method->DataBlockOffset)
        return STATUS_INVALID_DEVICE_REQUEST;

    InBuffer = Buffer + Method->DataBlockOffset;

    switch (Method->MethodId) {
    case AddSession:
        status = BaseExecuteAddSession(Fdo,
                                       InBuffer,
                                       Method->SizeDataBlock,
                                       Buffer + Method->DataBlockOffset,
                                       BufferSize - Method->DataBlockOffset,
                                       BytesWritten);
        break;

    default:
        return STATUS_WMI_ITEMID_NOT_FOUND;
    }

    Method->SizeDataBlock = (ULONG)*BytesWritten;
    *BytesWritten += Method->DataBlockOffset;
    Method->WnodeHeader.BufferSize = (ULONG)*BytesWritten;

    return status;
}

#line 3010 "src/xeniface/wmi.c"
NTSTATUS
WmiRegInfo(
    IN  PXENIFACE_FDO       Fdo,
    IN  PIO_STACK_LOCATION  Stack,
    OUT ULONG_PTR*          BytesWritten
   )
{
    size_t                  mofnamesz;
    WMIREGGUID*             guid;
    WMIREGINFO*             reginfo;
    WMIREGGUID*             guiddata;
    UCHAR*                  mofnameptr;
    UCHAR*                  regpath;
    ULONG                   RequiredSize;
    PUNICODE_STRING         RegistryPath;

    const int entries = 4;
    const static UNICODE_STRING mofname = RTL_CONSTANT_STRING(L"XENIFACEMOF");

    Trace("%s\n",__FUNCTION__);

    if  (Stack->Parameters.WMI.DataPath == WMIREGISTER)
        mofnamesz = mofname.Length + sizeof(USHORT);
    else
        mofnamesz = 0;

    RegistryPath = RegistryGetPath();
    if (!AccessWmiBuffer(Stack->Parameters.WMI.Buffer, FALSE,
                         &RequiredSize,
                         Stack->Parameters.WMI.BufferSize,
                         WMI_BUFFER, sizeof(WMIREGINFO), (UCHAR **)&reginfo,
                         WMI_BUFFER, entries * sizeof(WMIREGGUID), (UCHAR **)&guiddata,
                         WMI_STRING, mofnamesz, &mofnameptr,
                         WMI_STRING, RegistryPath->Length + sizeof(USHORT), &regpath,
                         WMI_DONE)) {
        // reginfo is NULL if the buffer can't even hold a WMIREGINFO:
        // return the required size in its first ULONG, if there is room
        if (Stack->Parameters.WMI.BufferSize < sizeof(ULONG)) {
            *BytesWritten = 0;
            return STATUS_BUFFER_TOO_SMALL;
        }
        *(ULONG *)Stack->Parameters.WMI.Buffer = RequiredSize;
        *BytesWritten = sizeof(ULONG);
        return STATUS_BUFFER_TOO_SMALL;
    }

    if (Stack->Parameters.WMI.DataPath == WMIREGISTER) {
        reginfo->MofResourceName = (ULONG)((ULONG_PTR)mofnameptr - (ULONG_PTR)reginfo);
        WriteCountedUnicodeString(&mofname, mofnameptr);
        reginfo->RegistryPath = (ULONG)((ULONG_PTR)regpath - (ULONG_PTR)reginfo);
        WriteCountedUnicodeString(RegistryPath, regpath);
    }

    reginfo->BufferSize = RequiredSize;
    reginfo->NextWmiRegInfo = 0;
    reginfo->GuidCount = entries;

    guid = &reginfo->WmiRegGuid[0];
    guid->InstanceCount = 1;
    guid->Guid = OBJECT_GUID(XenStoreBase);
    guid->Flags = WMIREG_FLAG_INSTANCE_PDO;
    guid->Pdo = (ULONG_PTR)Fdo->PhysicalDeviceObject;
    ObReferenceObject(Fdo->PhysicalDeviceObject);

    guid = &reginfo->WmiRegGuid[1];
    guid->Guid = OBJECT_GUID(XenStoreSession);
    guid->Flags = 0;

    guid = &reginfo->WmiRegGuid[2];
    guid->InstanceCount = 1;
    guid->Guid = OBJECT_GUID(XenStoreWatchEvent);
    guid->Flags = WMIREG_FLAG_INSTANCE_PDO |
                  WMIREG_FLAG_EVENT_ONLY_GUID ;
    guid->Pdo = (ULONG_PTR)Fdo->PhysicalDeviceObject;
    ObReferenceObject(Fdo->PhysicalDeviceObject);

    guid = &reginfo->WmiRegGuid[3];
    guid->InstanceCount = 1;
    guid->Guid = OBJECT_GUID(XenStoreUnsuspendedEvent);
    guid->Flags = WMIREG_FLAG_INSTANCE_PDO |
                  WMIREG_FLAG_EVENT_ONLY_GUID ;
    guid->Pdo = (ULONG_PTR)Fdo->PhysicalDeviceObject;
    ObReferenceObject(Fdo->PhysicalDeviceObject);

    *BytesWritten = RequiredSize;
    return STATUS_SUCCESS;
}
