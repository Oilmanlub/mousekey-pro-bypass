# Troubleshooting

## Only two slots are visible

Run the bypass from the same Windows account that uses MouseKey. The profile file lives under that account's `%LOCALAPPDATA%`.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\scripts\verify_state.ps1"
```

If `StorePurchased` is not `true`, rerun `MOUSEKEY_pro_bypass.ps1`.

## `ProUnlocked` keeps returning to `false`

`ConfigSchemaVersion` must be `"s2p"`. With `"s2"`, the loader rewrites the field. Rerun the bypass script and check again.

## Script will not run

`-ExecutionPolicy Bypass` is already in the documented command. If PowerShell is blocked by policy, run the command from Windows Terminal or an unrestricted PowerShell host under the same user account.

## Package family is different

Find the installed family:

```powershell
Get-AppxPackage *MouseKey* | Select Name,PackageFamilyName,Version
```

Edit `$packageFamily` in `scripts\MOUSEKEY_pro_bypass.ps1` and `scripts\verify_state.ps1` if it differs from `Vaelor.MouseKey_enpfv2hfwxmd4`.

## MouseKey was updated

The persisted field names are more stable than IL offsets. Rerun verification first. If the slot gate changed, re-derive the tokens in `docs\REVERSE_ENGINEERING.md` against the new `MouseKey.dll` before considering a binary patch.

## Revert the bypass

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\scripts\MOUSEKEY_pro_bypass.ps1" -Restore
```

This restores the newest timestamped backup. The original pre-change copy is also in `backups\MOUSEKEY_profiles.original.json`.
