# Builds TaskManager.exe and stores the app icon in it (Blood has no way to do that itself).
param([string]$Out = "TaskManager.exe")
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
& "$PSScriptRoot\make_scripts.ps1"
blood build taskman.main -o $Out
if ($LASTEXITCODE -ne 0) { throw "The build failed." }

Add-Type -Namespace Win32 -Name Resources -MemberDefinition @"
[DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] public static extern IntPtr BeginUpdateResource(string file, bool deleteExisting);
[DllImport("kernel32.dll", SetLastError = true)] public static extern bool UpdateResource(IntPtr update, IntPtr type, IntPtr name, ushort language, byte[] data, uint size);
[DllImport("kernel32.dll", SetLastError = true)] public static extern bool EndUpdateResource(IntPtr update, bool discard);
"@

# An .ico is a directory followed by the images. A program file wants each image as its own
# resource (type 3) and a copy of the directory that names them by number (type 14).
$ico = [IO.File]::ReadAllBytes("$PSScriptRoot\assets\app.ico")
$count = [BitConverter]::ToUInt16($ico, 4)
$group = New-Object IO.MemoryStream
$group.Write($ico, 0, 6)
$update = [Win32.Resources]::BeginUpdateResource((Join-Path $PSScriptRoot $Out), $false)
if ($update -eq [IntPtr]::Zero) { throw "Cannot open $Out. Is it running?" }
for ($i = 0; $i -lt $count; $i++) {
    $entry = 6 + 16 * $i
    $size = [BitConverter]::ToUInt32($ico, $entry + 8)
    $at = [BitConverter]::ToUInt32($ico, $entry + 12)
    $image = New-Object byte[] $size
    [Array]::Copy($ico, $at, $image, 0, $size)
    $id = $i + 1
    if (-not [Win32.Resources]::UpdateResource($update, [IntPtr]3, [IntPtr]$id, 0, $image, $size)) { throw "Could not store image $id." }
    $group.Write($ico, $entry, 12)
    $group.Write([BitConverter]::GetBytes([uint16]$id), 0, 2)
}
$bytes = $group.ToArray()
if (-not [Win32.Resources]::UpdateResource($update, [IntPtr]14, [IntPtr]1, 0, $bytes, $bytes.Length)) { throw "Could not store the icon list." }
if (-not [Win32.Resources]::EndUpdateResource($update, $false)) { throw "Could not save $Out." }
"Built $Out with its icon."