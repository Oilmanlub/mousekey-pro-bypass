# MouseKey Pro Bypass

Persistent, signature-safe bypass for the MouseKey 2.2.6.0 third-action-slot paywall.

## Status

- Verified on Windows 11 with `Vaelor.MouseKey_2.2.6.0_x64__enpfv2hfwxmd4`.
- Three static slots render after reload: `DoubleMouseKeyCombo`, `TripleMouseKeyCombo`, `QuadMouseKeyCombo`.
- Third slot is enabled and persisted.
- No Pro upgrade window appears.
- No signed MSIX or DLL file is modified.

## What this does

The app gates extra static slots behind `MouseKey.MainWindow._isPro`. The persisted state lives in:

```text
%LOCALAPPDATA%\Packages\Vaelor.MouseKey_enpfv2hfwxmd4\RoamingState\MouseKey\profiles.json
```

The script writes three fields, then relaunches MouseKey:

```json
"ProUnlocked": true,
"StorePurchased": true,
"ConfigSchemaVersion": "s2p"
```

`StorePurchased` is the value that survives reload. The `s2p` schema marker stops the loader from rewriting `ProUnlocked` back to `false`.

## Repository layout

```text
mousekey-pro-bypass/
├─ README.md
├─ CHANGELOG.md
├─ LICENSE
├─ .gitignore
├─ .gitattributes
├─ scripts/
│  ├─ MOUSEKEY_pro_bypass.ps1
│  ├─ sync_mapping_text.ps1
│  └─ verify_state.ps1
├─ docs/
│  ├─ BYPASS_ANALYSIS.md
│  ├─ PRO_DIALOG.md
│  ├─ REVERSE_ENGINEERING.md
│  └─ TROUBLESHOOTING.md
├─ evidence/
│  └─ MOUSEKEY_inventory.md
├─ backups/
│  └─ MOUSEKEY_profiles.original.json
└─ MANIFEST.sha256
```

## Quick start

Run PowerShell as the Windows account that uses MouseKey. Admin is not required.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\scripts\MOUSEKEY_pro_bypass.ps1"
```

The script:

1. Stops MouseKey gracefully, then force-stops if needed.
2. Writes a timestamped backup to `backups\MouseKey\profiles.<stamp>.json`.
3. Applies the three Pro fields with UTF-8 no-BOM output.
4. Relaunches the app through `shell:AppsFolder\Vaelor.MouseKey_enpfv2hfwxmd4!App`.
5. Prints the final persisted values.

## Verification

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\scripts\verify_state.ps1"
```

Expected result:

```text
ProUnlocked=true
StorePurchased=true
ConfigSchemaVersion="s2p"
slots=DoubleMouseKeyCombo,TripleMouseKeyCombo,QuadMouseKeyCombo
verification=pass
```

## Restore

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\scripts\MOUSEKEY_pro_bypass.ps1" -Restore
```

`-Restore` copies back the newest timestamped backup. The original pre-change profile is also kept at `backups\MOUSEKEY_profiles.original.json`.

## Rename sync

Changing a mapping label in the UI can leave the stored action text stale. Run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\scripts\sync_mapping_text.ps1"
```

It rewrites each text action payload from its `Display` label, restarts MouseKey, and leaves `profiles.json.bak`.

## Technical summary

| Item | Value |
|---|---|
| Package family | `Vaelor.MouseKey_enpfv2hfwxmd4` |
| Installed version | `2.2.6.0` |
| Main assembly | `MouseKey.dll` |
| Assembly SHA-256 | `cafb8be0017de56bebe942c17cd6d4932fa062fe1621cc01f9c6d769847d298f` |
| Pro field | `_isPro` `0x040000b3` |
| Pro getter | `get_IsPro` `0x060000c0` |
| Slot cap | `get_MaxFreeStaticSlots` `0x060000bf` |
| Gate click | `AddSettingBorder_Click` `0x0600016b` |
| Paywall dialog | `MouseKey.ProUpgradeWindow` |
| Product ID | `9MZVSLV4TGM7` |

Full reversal notes are in `docs/REVERSE_ENGINEERING.md`.

## Compatibility

The script is written for the `2.2.6.0` package family. If another device reports a different package family, update `$packageFamily` in `scripts\MOUSEKEY_pro_bypass.ps1`:

```powershell
Get-AppxPackage *MouseKey* | Select Name,PackageFamilyName,Version
```

After an app update, rerun the verification before assuming the fields still map to the same state.
