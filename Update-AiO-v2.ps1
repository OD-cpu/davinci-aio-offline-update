# da Vinci 1.0 AiO revised OFFLINE patch for the already-prepared v1 copy.
# Does not launch the program or send commands to the printer.
# Original installation is not modified. The v1 copy is retained as a backup.
$ErrorActionPreference = 'Stop'
$folder = Join-Path $env:LOCALAPPDATA 'XYZware-Offline-AiO'
$exe = Join-Path $folder 'XYZ.exe'
$backup = Join-Path $folder 'XYZ.exe.v1.bak'
$tmp = Join-Path $folder 'XYZ.exe.v2.tmp'
$oldHash = '7341745DC16B06D2C6573ED86F8511CA369A9322F6CA76D22DE25F13F4092776'
$newHash = 'A6E22A3483DB588D1AD7C0BBE85D97FF8BDB973CDC7ECC5203D332DDACAAE514'
function Hash($path) { (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash }
function Bytes([string]$hex) {
    $result = New-Object byte[] ($hex.Length / 2)
    for ($i = 0; $i -lt $result.Length; $i++) {
        $result[$i] = [Convert]::ToByte($hex.Substring($i*2,2),16)
    }
    return ,$result
}
function Patch([byte[]]$data,[int]$offset,[string]$before,[string]$after) {
    [byte[]]$old = Bytes $before
    [byte[]]$new = Bytes $after
    if ($old.Length -ne $new.Length) { throw 'Patch length mismatch' }
    for ($i = 0; $i -lt $old.Length; $i++) {
        if ($data[$offset+$i] -ne $old[$i]) { throw ('Unexpected bytes at {0:X}' -f $offset) }
    }
    [Array]::Copy($new,0,$data,$offset,$new.Length)
}
if (!(Test-Path -LiteralPath $exe -PathType Leaf)) { throw "Cannot find v1 offline copy: $exe" }
if (Get-Process XYZ -ErrorAction SilentlyContinue) { throw 'Close XYZware completely first.' }
$actual = Hash $exe
if ($actual -eq $newHash) { Write-Host "Already patched v2: $exe"; return }
if ($actual -ne $oldHash) { throw 'Unexpected executable hash; no changes made.' }
if ((Test-Path -LiteralPath $backup) -or (Test-Path -LiteralPath $tmp)) { throw 'Existing backup or temporary file; no changes made.' }
# Ensure the manufacturer's original temporary folder exists.
$cacheDir = Join-Path ([Environment]::GetFolderPath('ApplicationData')) 'Temp'
$cache = Join-Path $cacheDir 'firmwareForceF10SA.bin'
if (Test-Path -LiteralPath $cache) {
    if ((Hash $cache) -ne '2140B38A865EE873DA527162C0C1CEBB60DF9569879365F85A23AF1618DBB7DC') {
        throw 'Different firmware file in cache. No changes made.'
    }
}
[byte[]]$data = [IO.File]::ReadAllBytes($exe)
# Reconnect and perform the manufacturer's normal idle/status checks first.
# Only a manual click enables the embedded AiO firmware branch.
# Retain original model/region and version checks and the printer handshake.
Patch $data 0x28CC9 '7e9d0000047bda1300047ea00000047b690000047b18180004283001000a2c0802282f02000600002a' '0272ddba00707d72020004021416282d0200060272170200707d72020004000000000000000000002a'
Patch $data 0x2D570 'ddba0070' '73be0070'
Patch $data 0x2D5A7 'ddba0070' '73be0070'
Patch $data 0x2D605 'ddba0070' '73be0070'
Patch $data 0x2D61B 'ddba0070' '73be0070'
Patch $data 0x2D62D 'ddba0070' '73be0070'
Patch $data 0x2B6A5 '141322032c050313222b39112128fe01000a749800000125166fff01000a2520102700006f0002000a6f0102000a6f0202000a73e201000a6fe301000a280400002b13221413231122066f0402000a13230211236f3d0200067d72020004161324' '027b7202000472ddba0070283001000a2c480272170200707d720200047e9d0000047bda1300047ea00000047b690000047b18180004283001000a2c1d7ea00000047e9d0000047bd61300046faf0100062513241a3ba3020000dd961600000000'
$sha = [Security.Cryptography.SHA256]::Create()
try { $actual = [BitConverter]::ToString($sha.ComputeHash($data)).Replace('-','') } finally { $sha.Dispose() }
if ($actual -ne $newHash) { throw 'Unexpected v2 hash; no changes made.' }
New-Item -ItemType Directory -Path $cacheDir -Force | Out-Null
[IO.File]::WriteAllBytes($tmp,$data)
if ((Hash $tmp) -ne $newHash) { throw 'Temporary file hash mismatch.' }
[IO.File]::Replace($tmp,$exe,$backup)
if ((Hash $exe) -ne $newHash -or (Hash $backup) -ne $oldHash) { throw 'Final hash verification failed; do not run.' }
Write-Host "Revised offline copy is ready: $exe"
Write-Host "Previous copy backed up: $backup"
Write-Host 'No firmware has been transferred. Start XYZ.exe manually.'
