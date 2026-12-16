// Test client for QubesOS/qubes-core-agent-windows#19: sends one request to qrexec-agent's trigger pipe the way
// qrexec-client-vm does (trigger_service_params, then size and UTF-16 string of the user name and of the command line),
// but opens the data pipe with identification-level quality of service.
//   rv3-ident.exe self  <user> <command line> <log file>
//   rv3-ident.exe relay <user> <command line> <log file>
// "relay" first waits for a client on its own pipe \\.\pipe\rv3w-ident, impersonates it (a standard user gets only an
// identification-level token of another account), and writes the request while impersonating, with dynamic tracking.
using System;
using System.ComponentModel;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

public static class Rv3Ident
{
    const uint GENERIC_READ = 0x80000000, GENERIC_WRITE = 0x40000000, OPEN_EXISTING = 3;
    const uint PIPE_ACCESS_INBOUND = 1;
    const uint SECURITY_SQOS_PRESENT = 0x00100000, SECURITY_IDENTIFICATION = 0x00010000, SECURITY_CONTEXT_TRACKING = 0x00040000;
    const int ERROR_FILE_NOT_FOUND = 2, ERROR_PIPE_BUSY = 231, ERROR_PIPE_CONNECTED = 535;
    static readonly IntPtr INVALID = new IntPtr(-1);
    static StreamWriter log;

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern IntPtr CreateNamedPipeW(string name, uint openMode, uint pipeMode, uint maxInstances, uint outSize, uint inSize, uint timeout, IntPtr sa);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool ConnectNamedPipe(IntPtr pipe, IntPtr overlapped);
    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern IntPtr CreateFileW(string name, uint access, uint share, IntPtr sa, uint disposition, uint flags, IntPtr template);
    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern bool WaitNamedPipeW(string name, uint timeout);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool ReadFile(IntPtr file, byte[] buffer, uint size, out uint read, IntPtr overlapped);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool WriteFile(IntPtr file, byte[] buffer, uint size, out uint written, IntPtr overlapped);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool CloseHandle(IntPtr handle);
    [DllImport("kernel32.dll")]
    static extern IntPtr GetCurrentThread();
    [DllImport("advapi32.dll", SetLastError = true)]
    static extern bool ImpersonateNamedPipeClient(IntPtr pipe);
    [DllImport("advapi32.dll", SetLastError = true)]
    static extern bool RevertToSelf();
    [DllImport("advapi32.dll", SetLastError = true)]
    static extern bool OpenThreadToken(IntPtr thread, uint access, bool openAsSelf, out IntPtr token);
    [DllImport("advapi32.dll", SetLastError = true)]
    static extern bool GetTokenInformation(IntPtr token, int infoClass, IntPtr info, uint size, out uint returned);
    [DllImport("advapi32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern bool ConvertSidToStringSidW(IntPtr sid, out IntPtr sidString);
    [DllImport("kernel32.dll")]
    static extern IntPtr LocalFree(IntPtr mem);

    static void Log(string line)
    {
        log.WriteLine("   " + line);
        log.Flush();
    }

    static string Err(int code)
    {
        return code + " (" + new Win32Exception(code).Message + ")";
    }

    static void DescribeThreadToken(string when)
    {
        IntPtr token;
        if (!OpenThreadToken(GetCurrentThread(), 0x0008 /* TOKEN_QUERY */, true, out token))
        {
            Log(when + ": thread token not readable: " + Err(Marshal.GetLastWin32Error()));
            return;
        }
        IntPtr mem = Marshal.AllocHGlobal(512);
        uint n;
        string level = "?", sid = "?";
        if (GetTokenInformation(token, 9 /* TokenImpersonationLevel */, mem, 512, out n))
            level = new string[] { "Anonymous", "Identification", "Impersonation", "Delegation" }[Marshal.ReadInt32(mem)];
        if (GetTokenInformation(token, 1 /* TokenUser */, mem, 512, out n))
        {
            IntPtr text;
            if (ConvertSidToStringSidW(Marshal.ReadIntPtr(mem), out text))
            {
                sid = Marshal.PtrToStringUni(text);
                LocalFree(text);
            }
        }
        Marshal.FreeHGlobal(mem);
        CloseHandle(token);
        Log(when + ": thread token of " + sid + ", impersonation level " + level);
    }

    static void ReadExact(IntPtr pipe, byte[] buffer)
    {
        uint done = 0;
        while (done < buffer.Length)
        {
            byte[] part = new byte[buffer.Length - done];
            uint got;
            if (!ReadFile(pipe, part, (uint)part.Length, out got, IntPtr.Zero) || got == 0)
                throw new Win32Exception(Marshal.GetLastWin32Error());
            Array.Copy(part, 0, buffer, done, got);
            done += got;
        }
    }

    static byte[] Request(string user, string command)
    {
        MemoryStream ms = new MemoryStream();
        byte[] p = new byte[128]; // struct trigger_service_params: service_name[64], target_domain[32], request_id[32]
        Encoding.ASCII.GetBytes("qubes.NotifyTools").CopyTo(p, 0);
        Encoding.ASCII.GetBytes("dom0").CopyTo(p, 64);
        ms.Write(p, 0, p.Length);
        foreach (string s in new string[] { user, command })
        {
            byte[] b = Encoding.Unicode.GetBytes(s + "\0");
            ms.Write(BitConverter.GetBytes((ulong)b.Length), 0, 8);
            ms.Write(b, 0, b.Length);
        }
        return ms.ToArray();
    }

    public static int Main(string[] args)
    {
        string mode = args[0], user = args[1], command = args[2];
        log = new StreamWriter(args[3], false);
        Thread watchdog = new Thread(() => { Thread.Sleep(75000); Log("timed out"); Environment.Exit(1460); });
        watchdog.IsBackground = true;
        watchdog.Start();

        IntPtr own = INVALID;
        if (mode == "relay")
        {
            own = CreateNamedPipeW(@"\\.\pipe\rv3w-ident", PIPE_ACCESS_INBOUND, 0, 1, 4096, 4096, 0, IntPtr.Zero);
            if (own == INVALID)
            {
                Log("own pipe: CreateNamedPipe failed: " + Err(Marshal.GetLastWin32Error()));
                return 1;
            }
            Log("own pipe \\\\.\\pipe\\rv3w-ident: waiting for a client");
            if (!ConnectNamedPipe(own, IntPtr.Zero) && Marshal.GetLastWin32Error() != ERROR_PIPE_CONNECTED)
            {
                Log("own pipe: ConnectNamedPipe failed: " + Err(Marshal.GetLastWin32Error()));
                return 1;
            }
            byte[] first = new byte[1];
            ReadExact(own, first);
            Log("own pipe: a client connected and wrote a byte");
        }

        IntPtr fromAgent = INVALID;
        while (fromAgent == INVALID)
        {
            fromAgent = CreateFileW(@"\\.\pipe\qrexec_trigger", GENERIC_READ, 0, IntPtr.Zero, OPEN_EXISTING, 0, IntPtr.Zero);
            int e = Marshal.GetLastWin32Error();
            if (fromAgent == INVALID)
            {
                if (e != ERROR_PIPE_BUSY)
                {
                    Log("trigger pipe: open failed: " + Err(e));
                    return e;
                }
                WaitNamedPipeW(@"\\.\pipe\qrexec_trigger", 5000);
            }
        }
        byte[] size = new byte[4];
        ReadExact(fromAgent, size);
        byte[] name = new byte[BitConverter.ToUInt32(size, 0)];
        ReadExact(fromAgent, name);
        string dataPipe = Encoding.Unicode.GetString(name).TrimEnd('\0');

        uint flags = SECURITY_SQOS_PRESENT | SECURITY_IDENTIFICATION | (mode == "relay" ? SECURITY_CONTEXT_TRACKING : 0);
        IntPtr toAgent = INVALID;
        for (int i = 0; i < 500 && toAgent == INVALID; i++)
        {
            toAgent = CreateFileW(dataPipe, GENERIC_WRITE, 0, IntPtr.Zero, OPEN_EXISTING, flags, IntPtr.Zero);
            int e = Marshal.GetLastWin32Error();
            if (toAgent == INVALID && e != ERROR_FILE_NOT_FOUND)
            {
                Log("trigger data pipe: open failed: " + Err(e));
                return e;
            }
            if (toAgent == INVALID)
                Thread.Sleep(10);
        }
        Log("trigger data pipe opened with identification-level quality of service" + (mode == "relay" ? " and dynamic tracking" : ""));

        if (mode == "relay")
        {
            if (!ImpersonateNamedPipeClient(own))
            {
                Log("own pipe: ImpersonateNamedPipeClient failed: " + Err(Marshal.GetLastWin32Error()));
                return 1;
            }
            DescribeThreadToken("after ImpersonateNamedPipeClient on the own pipe");
        }

        byte[] request = Request(user, command);
        uint written;
        bool ok = WriteFile(toAgent, request, (uint)request.Length, out written, IntPtr.Zero);
        int werr = Marshal.GetLastWin32Error();
        if (mode == "relay" && !RevertToSelf())
            return 1;
        Log("request for user '" + user + "' written" + (mode == "relay" ? " while impersonating" : "") + ": " +
            (ok ? written + " of " + request.Length + " bytes" : "failed: " + Err(werr)));

        CloseHandle(toAgent);
        CloseHandle(fromAgent);
        if (own != INVALID)
            CloseHandle(own);
        log.Close();
        return ok ? 0 : werr;
    }
}
