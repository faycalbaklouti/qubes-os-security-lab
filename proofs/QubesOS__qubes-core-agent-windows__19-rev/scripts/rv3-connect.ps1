# Runs as SYSTEM from a scheduled task: connects to the test client's pipe \\.\pipe\rv3w-ident (impersonation level allowed),
# writes one byte and stays connected while the test client uses the connection.
$c = New-Object System.IO.Pipes.NamedPipeClientStream('.', 'rv3w-ident', [System.IO.Pipes.PipeDirection]::Out,
    [System.IO.Pipes.PipeOptions]::None, [System.Security.Principal.TokenImpersonationLevel]::Impersonation)
try {
    $c.Connect(30000)
    $c.WriteByte(65)
    $c.Flush()
    Start-Sleep -Seconds 20
} finally {
    $c.Dispose()
}
