# Prepares a separate, offline XYZware Pro-e copy for da Vinci 1.0 AiO.
# Requires an installed, exact verified XYZware Pro-e 1.3.0.4 build.
# This script does not run XYZware or send printer commands.
param(
    [string]$InstallFolder = 'C:\Program Files (x86)\XYZwarePro-e'
)
$ErrorActionPreference = 'Stop'
$source = Join-Path $InstallFolder 'XYZ.exe'
$target = Join-Path $env:LOCALAPPDATA 'XYZware-Offline-AiO'
$exe = Join-Path $target 'XYZ.exe'
$cacheDir = Join-Path ([Environment]::GetFolderPath('ApplicationData')) 'Temp'
$cache = Join-Path $cacheDir 'firmwareForceF10SA.bin'
$oldHash = '4A766061050C81BE3AC9631FA0F9B84257FC514D9D0F08914CA4279D1D96839D'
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
if (!(Test-Path -LiteralPath $source -PathType Leaf)) { throw "Cannot find $source. Install XYZware Pro-e 1.3.0.4 or specify -InstallFolder." }
if ((Hash $source) -ne $oldHash) { throw 'Installed XYZ.exe does not match the verified build; no changes made.' }
if (Get-Process XYZ -ErrorAction SilentlyContinue) { throw 'Close XYZware completely first.' }
if (Test-Path -LiteralPath $target) {
    if ((Test-Path -LiteralPath $exe -PathType Leaf) -and ((Hash $exe) -eq $newHash)) {
        Write-Host "The offline copy is already prepared: $exe"
        return
    }
    throw "Offline folder already exists: $target. For a v1 copy use Update-AiO-v2.ps1; otherwise move the folder aside."
}
if (Test-Path -LiteralPath $cache) {
    if ((Hash $cache) -ne '2140B38A865EE873DA527162C0C1CEBB60DF9569879365F85A23AF1618DBB7DC') {
        throw 'Different firmware file in cache. No changes made.'
    }
}
[byte[]]$data = [IO.File]::ReadAllBytes($source)
# Restore the upgrade button and invoke the original embedded AiO firmware path.
# Replace the remote lookup with a one-shot manual invocation, checking model and region.
# The normal printer-ready checks and original transfer code are retained.
Patch $data 0x271A6 '027b7e0200046faf03000a' '0000000000000000000000'
Patch $data 0x28CC9 '7ea00000047bca000004173309021416282d0200062a020317282c0200062c08021416282d0200062a' '0272ddba00707d72020004021416282d0200060272170200707d72020004000000000000000000002a'
Patch $data 0x2B6A5 '141322032c050313222b39112128fe01000a749800000125166fff01000a2520102700006f0002000a6f0102000a6f0202000a73e201000a6fe301000a280400002b13221413231122066f0402000a13230211236f3d0200067d72020004161324' '027b7202000472ddba0070283001000a2c480272170200707d720200047e9d0000047bda1300047ea00000047b690000047b18180004283001000a2c1d7ea00000047e9d0000047bd61300046faf0100062513241a3ba3020000dd961600000000'
$sha = [Security.Cryptography.SHA256]::Create()
try { $actual = [BitConverter]::ToString($sha.ComputeHash($data)).Replace('-','') } finally { $sha.Dispose() }
if ($actual -ne $newHash) { throw 'Unexpected patched executable hash; no changes made.' }
Write-Host 'Copying installation to a separate folder (this can take a minute)...'
Copy-Item -LiteralPath $InstallFolder -Destination $target -Recurse
[IO.File]::WriteAllBytes($exe,$data)
if ((Hash $exe) -ne $newHash) { throw 'Final hash verification failed; do not run.' }
New-Item -ItemType Directory -Path $cacheDir -Force | Out-Null
Write-Host "Ready: $exe"
Write-Host 'Original installation unchanged. Nothing has been flashed.'
Write-Host 'Launch the offline XYZ.exe manually, connect the AiO, and open Help (?).'
