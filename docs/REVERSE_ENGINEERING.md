# Reverse engineering notes

Target: `MouseKey.dll` from `Vaelor.MouseKey_2.2.6.0_x64__enpfv2hfwxmd4`.

## Assembly identity

| Property | Value |
|---|---|
| Size | `668672` bytes |
| SHA-256 | `cafb8be0017de56bebe942c17cd6d4932fa062fe1621cc01f9c6d769847d298f` |
| Image | IL-only modern .NET / WPF |
| Launcher | `MouseKey.exe` |

## Pro state chain

```text
LoadProfilesSafe (0x060001aa)
    -> PersistedRoot.get_ProUnlocked (0x060003a6)
    -> PersistedRoot.get_StorePurchased (0x060003a8)
    -> PersistedRoot.get_ConfigSchemaVersion (0x060003ac)
    -> MainWindow._isPro (0x040000b3)
    -> MainWindow.get_IsPro (0x060000c0)

SaveProfilesSafe (0x060001a8)
    -> writes _isPro, _storePurchased, _grandfatheredFreeSlotLimit
    -> writes ConfigSchemaVersion
```

`_storePurchased` is the persisted flag that survives reload. With `ConfigSchemaVersion: "s2"`, the loader can rewrite `ProUnlocked` back to `false`; `"s2p"` keeps the Pro fields stable.

## Gate methods

| Method | Token | File offset | Role |
|---|---:|---:|---|
| `get_MaxFreeStaticSlots` | `0x060000bf` | `19354` | Starts from `ldc.i4.2`; widens only via `_grandfatheredFreeSlotLimit` |
| `get_IsPro` | `0x060000c0` | `19368` | Returns `_isPro` |
| `ApplyFreeTierLayout` | `0x0600012a` | `28344` | Branches on `_isPro`; caps `_visibleStaticSlots` |
| `ShowProUpgradeIfNeeded` | `0x06000140` | `31560` | Opens `ProUpgradeWindow` when `_isPro` is false |
| `CheckStoreLicenseAsync` | `0x06000141` | `31644` | Store entitlement check |
| `AddSettingBorder_Click` | `0x0600016b` | — | Third-slot click gate; calls the paywall |
| `SaveProfilesSafe` | `0x060001a8` | `69900` | Persists Pro state |
| `LoadProfilesSafe` | `0x060001aa` | `71544` | Restores Pro state |

## `get_IsPro` body

Tiny header: `0x1e` at file offset `19368`.

IL bytes:

```text
02 7b b3 00 00 04 2a
```

Decoded:

```il
ldarg.0
ldfld  bool MouseKey.MainWindow::_isPro
ret
```

## `get_MaxFreeStaticSlots` body

Tiny header; IL size `13`; five instructions:

```text
ldc.i4.2
ldarg.0
ldfld  int32 MouseKey.MainWindow::_grandfatheredFreeSlotLimit
call   int32 [System.Runtime]System.Math::Max(int32, int32)
ret
```

Free tier is hard-floored at two static slots.

## Paywall strings

| Token | Text |
|---|---|
| `0x70001fe3` | `Pro features` |
| `0x70002019` | `multiple profiles` |
| `0x70002939` | `unlimited action slots` |
| `0x70003f25` | `MouseKey Pro` |
| `0x70003f3f` | `Could not connect to the Microsoft Store. Please try again.` |
| `0x70003ed3` | `Thank you! MouseKey Pro is now unlocked.` |
| `0x70003fb7` | `ms-windows-store://pdp/?productid=9MZVSLV4TGM7` |
| `0x70001da1` | `Slot3Wrapper` |
| `0x70001dbb` | `Slot4Wrapper` |

## Binary-patch fallback (not used)

The smallest IL patch is in `get_IsPro`:

```text
file offset 19368:
  1e 02 7b b3 00 00 04 2a
becomes:
  1e 17 2a
```

That changes the body to `ldc.i4.1; ret`, forcing Pro at every call site.

This is not applied by the shipped script. Editing `C:\Program Files\WindowsApps` breaks the signed MSIX identity and needs a repack/re-sign flow or a test copy. The persisted-state bypass avoids that problem.

## Observed UI after bypass

```text
DoubleMouseKeyCombo
TripleMouseKeyCombo
QuadMouseKeyCombo
PlusButtonText
QuadToggle = On
```

Final persisted state:

```text
ProUnlocked=true
StorePurchased=true
ConfigSchemaVersion="s2p"
QuadEnabled=true
QuadMouseButton="Left"
```
