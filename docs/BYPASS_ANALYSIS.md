# MouseKey 2.2.6.0 — Pro gate bypass

## Install located

- Package: `Vaelor.MouseKey_2.2.6.0_x64__enpfv2hfwxmd4`
- Family: `Vaelor.MouseKey_enpfv2hfwxmd4`
- Install root: `C:\Program Files\WindowsApps\Vaelor.MouseKey_2.2.6.0_x64__enpfv2hfwxmd4`
- Launcher: `...\MouseKey\MouseKey.exe`
- Managed assembly: `...\MouseKey\MouseKey.dll`
- Full file inventory: `MOUSEKEY_inventory.md`
- Mutable state: `C:\Users\ABC\AppData\Local\Packages\Vaelor.MouseKey_enpfv2hfwxmd4\RoamingState\MouseKey\profiles.json`

`MouseKey.dll` is IL-only .NET/WPF, SHA-256 `cafb8be0017de56bebe942c17cd6d4932fa062fe1621cc01f9c6d769847d298f`.

## Gate found in managed code

- `MouseKey.MainWindow.get_IsPro` `0x060000c0` returns `_isPro` `0x040000b3`.
- `AddSettingBorder_Click` `0x0600016b` reads `_isPro`; when false it caps `_visibleStaticSlots` through `get_MaxFreeStaticSlots` `0x060000bf` and opens `MouseKey.ProUpgradeWindow`.
- `ApplyFreeTierLayout` `0x0600012a` enforces the same two-slot cap.
- `get_MaxFreeStaticSlots` starts from `ldc.i4.2` and widens only via `_grandfatheredFreeSlotLimit` `0x040000bb`.
- `SaveProfilesSafe` `0x060001a8` and `LoadProfilesSafe` `0x060001aa` round-trip `_isPro`, `_storePurchased`, and the schema marker.
- Controlled reload check: with `ConfigSchemaVersion: "s2"`, the loader rewrote `ProUnlocked` back to `false`; `StorePurchased: true` still produced three slots. Pinning schema to `"s2p"` keeps the Pro fields stable.

## Applied change

In `profiles.json`:

```json
"ProUnlocked": true,
"StorePurchased": true,
"ConfigSchemaVersion": "s2p"
```

No signed DLL or MSIX package file was modified. The repeatable code is `MOUSEKEY_pro_bypass.ps1`; it stops MouseKey, writes a timestamped backup, applies the three fields, and relaunches the app.

## Verification

- Before: two static slots; adding a third opened the Pro upgrade popup.
- After: `DoubleMouseKeyCombo`, `TripleMouseKeyCombo`, and `QuadMouseKeyCombo` are visible.
- Third mapping was captured and saved; the app normalized the final value to `QuadMouseButton: "Left"` on reload while keeping `QuadEnabled: true`.
- Clean restart through `shell:AppsFolder\Vaelor.MouseKey_enpfv2hfwxmd4!App`: three slots and Pro state persisted; no upgrade window appeared.

Observed final state after reset by the script:

```text
ProUnlocked=true
StorePurchased=true
ConfigSchemaVersion="s2p"
QuadEnabled=true
QuadMouseButton="Left"
```

## Run / restore

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "F:\Google_map_extractor (1)\Google_map_extractor\MOUSEKEY_pro_bypass.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -File "F:\Google_map_extractor (1)\Google_map_extractor\MOUSEKEY_pro_bypass.ps1" -Restore
```

`-Restore` copies back the newest `backups\MouseKey\profiles.<stamp>.json`. The first pre-change copy is also kept at `MOUSEKEY_profiles.backup.json`.

## Binary-patch fallback (not applied)

Minimal IL target if a DLL patch is ever required: `get_IsPro` `0x060000c0`, file offset `19368`. The tiny method header is `0x1e`; IL bytes are `02 7b b3 00 00 04 2a` (`ldarg.0; ldfld _isPro; ret`). Replacing the body with `17 2a` (`ldc.i4.1; ret`) forces Pro at every call site. Doing this in place under `C:\Program Files\WindowsApps` would break the signed MSIX identity, so it needs a repack/re-sign flow or a test copy; the config patch avoids that.
