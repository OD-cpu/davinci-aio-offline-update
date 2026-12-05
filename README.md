# da Vinci 1.0 AiO — offline firmware update

Restore the manufacturer’s firmware-update workflow for the XYZprinting da Vinci 1.0 AiO after the original online service became inaccessible. This uses the original firmware 3.0.0 embedded in XYZware Pro-e, rather than installing custom printer firmware or resetting cartridge chips.

## Compatibility

| Item | Tested configuration |
| --- | --- |
| Printer | da Vinci 1.0 AiO (European unit) |
| Initial printer firmware | 1.2.3 |
| Target firmware | 3.0.0 |
| Windows application | XYZware Pro-e 1.3.0.4 (exact build below) |
| Connection | USB |
| Shell | Windows PowerShell 5.1 |

The revised offline patch was successfully used on the above printer by the repository owner. The consolidated setup script produces the same executable byte-for-byte as that successful patch; the consolidated script itself has not been independently run on Windows. No intermediate firmware 1.2.4 was needed in the reported successful update. Other models, builds and regions are not verified.

**Warning:** A firmware update can render a printer unusable if interrupted or if the wrong image is used. Do not use on a da Vinci 1.0, 1.0A, Pro, Junior or another model. This is an unofficial repair workaround; use it at your own risk. It does not modify heater safety settings or install custom firmware.

## What you need

- An existing installation of the exact verified build of XYZware Pro-e 1.3.0.4. Obtain it from a trusted source. The version number alone is not sufficient: the script verifies the executable's SHA-256.
- Windows PowerShell 5.1.
- A stable USB connection and power supply, and an idle printer.
- The files in this repository (Code → Download ZIP, then extract).

No XYZprinting account, firmware download or server connection is needed for this update path. No proprietary executable, installer or firmware binary is distributed here.

## Procedure

### 1. Prepare the offline application

Close all instances of XYZware. Open Windows PowerShell in the extracted folder containing the scripts:

```powershell
Unblock-File -LiteralPath .\Prepare-AiO.ps1
Set-ExecutionPolicy -Scope Process RemoteSigned
.\Prepare-AiO.ps1
```

The execution policy applies to this PowerShell process only. If XYZware is installed elsewhere, use:

```powershell
.\Prepare-AiO.ps1 -InstallFolder 'D:\Applications\XYZwarePro-e'
```

The script checks the original executable hash, copies the installation to a separate folder under your local AppData, applies the patch and validates the resulting SHA-256. The original installation is unchanged. **Nothing has been flashed at this stage.**

### 2. Open the correct copy

Connect the idle da Vinci 1.0 AiO via USB and turn it on. Launch the offline executable, not your original desktop shortcut:

```powershell
$folder = Join-Path $env:LOCALAPPDATA 'XYZware-Offline-AiO'
Start-Process (Join-Path $folder 'XYZ.exe') -WorkingDirectory $folder
Get-Process XYZ | Select-Object Id,Path
```

Check that the process path ends in `XYZware-Offline-AiO\XYZ.exe`, not `Program Files (x86)\XYZwarePro-e\XYZ.exe`.

### 3. Run the firmware update

1. In XYZware, check the printer is connected and ready.
2. Open **? / Help / Info** in the top toolbar.
3. Confirm the printer type is **da Vinci 1.0 AiO** and its installed firmware is **1.2.3**. Stop if these differ from the tested configuration.
4. Click the firmware update button (French: **Mise à jour du microprogramme**). Follow the application's update prompt, if shown.
5. Allow the update to finish and the printer to restart. Do not unplug USB, turn off the printer or close XYZware while the update is in progress.
6. Reconnect if necessary after the update and verify firmware **3.0.0** in the printer information panel.

Check whether the filament cartridge requirement has been removed and test generic filament using temperatures appropriate for the material. Verify normal printer operation before leaving a print unattended.

## If you already used the earlier v1 patch

For existing users of the original offline setup (with its earlier patched executable), the actual successful revised script is included separately:

```powershell
Unblock-File -LiteralPath .\Update-AiO-v2.ps1
Set-ExecutionPolicy -Scope Process RemoteSigned
.\Update-AiO-v2.ps1
```

Close XYZware first. This script checks the exact earlier patched build, preserves it as `XYZ.exe.v1.bak`, and installs the revised executable. Then proceed from step 2. New users only need `Prepare-AiO.ps1`.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| Login server cannot be found | The update workflow does not need an XYZprinting login. Dismiss the account prompt. |
| No firmware update button | Verify that the running application is the offline copy. Close the original copy before relaunching. |
| Update fails after several seconds; printer LCD stays normal | Check the patched executable hash, USB connection, printer-ready status and model/version. If you used the old v1 patch, apply the v2 script above. |
| Installed executable hash mismatch | Stop. This is not the verified software build. Do not edit the hash or force the patch. |
| Existing offline folder | If it is an earlier known v1 copy, use the v2 script. Otherwise close XYZware and move that folder aside before rerunning the setup. |
| Different cached firmware file | Stop and inspect the conflicting file; do not flash an unverified image. |
| The printer does not restart or respond after an update | Do not repeatedly force firmware transfers. Seek model-specific repair help. |

## Technical details

The patch restores the firmware update button and selects the original embedded AiO firmware path on a manual update request, retaining the existing printer-ready checks, model/region selection and transfer workflow. It does not itself open the application or communicate with the printer. The patched application is a locally modified executable; it is not an original signed vendor binary.

Expected SHA-256 values:

```text
Original XYZ.exe:
4a766061050c81be3ac9631fa0f9b84257fc514d9d0f08914ca4279d1d96839d

Revised patched XYZ.exe:
a6e22a3483db588d1ad7c0bbe85d97ff8bdb973cdc7ecc5203d332ddacaae514

Embedded AiO firmware 3.0.0 (281136 bytes, header dvF10SA000+3.0.0):
2140b38a865ee873da527162c0c1cebb60df9569879365f85a23af1618dbb7dc
```

To verify your offline application:

```powershell
Get-FileHash (Join-Path $env:LOCALAPPDATA 'XYZware-Offline-AiO\XYZ.exe') -Algorithm SHA256
```

## Reverting the PC-side changes

The original XYZware installation remains untouched. Close the offline app and remove or move the separate `XYZware-Offline-AiO` folder if you no longer need it. **This does not downgrade or undo printer firmware already installed.**

## Project scope

This is an independent repair project, not affiliated with XYZprinting. The original application and firmware remain the property of their respective rights holders. Please do not upload proprietary binaries or serial numbers when reporting problems.

If reporting a result, include your printer model, starting firmware, XYZware version, the error message (if any), and whether the printer LCD changed.
