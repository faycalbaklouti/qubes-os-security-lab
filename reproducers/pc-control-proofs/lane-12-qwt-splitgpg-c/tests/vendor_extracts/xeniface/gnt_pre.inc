#line 561 "src/xeniface/ioctl_gnttab.c"
DECLSPEC_NOINLINE
NTSTATUS
IoctlGnttabMapForeignPages(
    __in     PXENIFACE_FDO  Fdo,
    __in     PVOID          Buffer,
    __in     ULONG          InLen,
    __in     ULONG          OutLen,
    __inout  PIRP           Irp
    )
{
    NTSTATUS status;
    PXENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN In1 = NULL;
    PXENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN_V2 In = NULL;
    // XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT_V2 is the same as XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT
    PXENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT Out = Irp->UserBuffer;
    ULONG NumberPages;
    PXENIFACE_GNTTAB_CONTEXT Context;
    ULONG ControlCode = IoGetCurrentIrpStackLocation(Irp)->Parameters.DeviceIoControl.IoControlCode;

    ASSERT(ControlCode == IOCTL_XENIFACE_GNTTAB_MAP_FOREIGN_PAGES || ControlCode == IOCTL_XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_V2);

    status = STATUS_NO_MEMORY;
    Context = __AllocatePoolWithTag(NonPagedPool, sizeof(*Context), XENIFACE_POOL_TAG);
    if (Context == NULL)
        goto fail1;

    Context->Type = XENIFACE_GNTTAB_CONTEXT_MAP;
    Context->Process = PsGetCurrentProcess();

    // This IOCTL uses METHOD_NEITHER so we directly access user memory.
    if (ControlCode == IOCTL_XENIFACE_GNTTAB_MAP_FOREIGN_PAGES) {
        status = STATUS_INVALID_BUFFER_SIZE;
        if (InLen < sizeof(XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN)
            || OutLen != sizeof(XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT))
            goto fail2;

        In1 = Buffer;
        NumberPages = (InLen - (ULONG)FIELD_OFFSET(XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN, References)) / sizeof(ULONG);
        status = __CaptureUserBuffer(Buffer, InLen, &In1);
        if (!NT_SUCCESS(status))
            goto fail3;

        Context->UseRequestId = TRUE;
        Context->RequestId = In1->RequestId;

        // legacy IOCTL, convert the input to v2
        status = STATUS_NO_MEMORY;
        In = __AllocatePoolWithTag(NonPagedPool, sizeof(*In), XENIFACE_POOL_TAG);
        if (In == NULL)
            goto fail4;

        In->RemoteDomain = In1->RemoteDomain;
        In->NumberPages = In1->NumberPages;
        In->NotifyOffset = In1->NotifyOffset;
        In->NotifyPort = In1->NotifyPort;
        In->Flags = In1->Flags;
        memcpy(&In->References, &In1->References, NumberPages * sizeof(ULONG));

        __FreeCapturedBuffer(In1);
        In1 = NULL;
    } else {
        status = STATUS_INVALID_BUFFER_SIZE;
        if (InLen < sizeof(XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN_V2)
            || OutLen != sizeof(XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_OUT_V2))
            goto fail2;

        In = Buffer;
        NumberPages = (InLen - (ULONG)FIELD_OFFSET(XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN_V2, References)) / sizeof(ULONG);
        status = __CaptureUserBuffer(Buffer, InLen, &In);
        if (!NT_SUCCESS(status))
            goto fail3;

        Context->UseRequestId = FALSE;
        Context->RequestId = 0;
    }

    // At this point we only access In.
    status = STATUS_INVALID_PARAMETER;
    if (In->NumberPages == 0 ||
        In->NumberPages > 1024 * 1024 ||
        In->NumberPages != NumberPages) {
        goto fail5;
    }

    if ((In->Flags & XENIFACE_GNTTAB_USE_NOTIFY_OFFSET) &&
        (In->NotifyOffset >= In->NumberPages * PAGE_SIZE)) {
        goto fail6;
    }

    status = STATUS_INVALID_BUFFER_SIZE;
    if (InLen != (ULONG)FIELD_OFFSET(XENIFACE_GNTTAB_MAP_FOREIGN_PAGES_IN_V2, References[In->NumberPages]))
        goto fail7;

    Context->RemoteDomain = In->RemoteDomain;
    Context->NumberPages = In->NumberPages;
    Context->Flags = In->Flags;
    Context->NotifyOffset = In->NotifyOffset;
    Context->NotifyPort = In->NotifyPort;

    Trace("> RemoteDomain %d, NumberPages %lu, Flags 0x%x, Offset 0x%x, Port %d, Process %p, Id %lu\n",
          Context->RemoteDomain, Context->NumberPages, Context->Flags, Context->NotifyOffset, Context->NotifyPort,
          Context->Process, Context->RequestId);

#if DBG
    for (ULONG PageIndex = 0; PageIndex < In->NumberPages; PageIndex++)
        Info("> Ref %d\n", In->References[PageIndex]);
#endif

    status = STATUS_INVALID_PARAMETER;
    if (FindGnttabIrp(Fdo, Context) != NULL)
        goto fail8;

    status = XENBUS_GNTTAB(MapForeignPages,
                           &Fdo->GnttabInterface,
                           Context->RemoteDomain,
                           Context->NumberPages,
                           In->References,
                           Context->Flags & XENIFACE_GNTTAB_READONLY,
                           &Context->Address);

    if (!NT_SUCCESS(status))
        goto fail9;

    status = STATUS_INSUFFICIENT_RESOURCES;
    Context->KernelVa = MmMapIoSpace(Context->Address, Context->NumberPages * PAGE_SIZE, MmCached);
    if (Context->KernelVa == NULL)
        goto fail10;

    status = STATUS_NO_MEMORY;
    Context->Mdl = IoAllocateMdl(Context->KernelVa, Context->NumberPages * PAGE_SIZE, FALSE, FALSE, NULL);
    if (Context->Mdl == NULL)
        goto fail11;

    MmBuildMdlForNonPagedPool(Context->Mdl);

    // map into user mode
/* MSVC pragma stripped */
    try {
        Context->UserVa = MmMapLockedPagesSpecifyCache(Context->Mdl,
                                                       UserMode,
                                                       MmCached,
                                                       NULL,
                                                       FALSE,
                                                       NormalPagePriority);
    } except (EXCEPTION_EXECUTE_HANDLER) {
        status = GetExceptionCode();
        goto fail12;
    }

    Trace("< Context %p, Irp %p, Address %p, KernelVa %p, UserVa %p\n",
          Context, Irp, Context->Address, Context->KernelVa, Context->UserVa);

    // Pass the result to user mode.
/* MSVC pragma stripped */
    try {
        ProbeForWrite(Out, OutLen, 1);
        Out->Address = Context->UserVa;
    } except(EXCEPTION_EXECUTE_HANDLER) {
        status = GetExceptionCode();
        Error("Exception 0x%lx while probing/writing output buffer at %p, size 0x%lx\n", status, Out, OutLen);
        goto fail13;
    }

    // Insert the IRP/context into the pending queue.
    // This also checks (again) if the request ID is unique for the calling process.
    Irp->Tail.Overlay.DriverContext[0] = Context;
    status = IoCsqInsertIrpEx(&Fdo->IrpQueue, Irp, NULL, Context);
    if (!NT_SUCCESS(status))
        goto fail14;

    __FreeCapturedBuffer(In);

    return STATUS_PENDING;

fail14:
    Error("Fail14\n");

fail13:
    Error("Fail13\n");
    MmUnmapLockedPages(Context->UserVa, Context->Mdl);

fail12:
    Error("Fail12\n");
    IoFreeMdl(Context->Mdl);

fail11:
    Error("Fail11\n");
    MmUnmapIoSpace(Context->KernelVa, Context->NumberPages * PAGE_SIZE);

fail10:
    Error("Fail10\n");
    ASSERT(NT_SUCCESS(XENBUS_GNTTAB(UnmapForeignPages,
                                    &Fdo->GnttabInterface,
                                    Context->Address
                                    )));

fail9:
    Error("Fail9\n");

fail8:
    Error("Fail8\n");

fail7:
    Error("Fail7\n");

fail6:
    Error("Fail6\n");

fail5:
    Error("Fail5\n");
    __FreeCapturedBuffer(In);

fail4:
    Error("Fail4\n");
    __FreeCapturedBuffer(In1);

fail3:
    Error("Fail3\n");

fail2:
    Error("Fail2\n");
    RtlZeroMemory(Context, sizeof(*Context));
    __FreePoolWithTag(Context, XENIFACE_POOL_TAG);

fail1:
    Error("Fail1 (%08x)\n", status);
    return status;
}
