<div align="center">

![Nintendo 3DS Sunset Showcase](assets/sunset_banner.gif)

# Nintendo 3DS (CTR-001 & All 3DS/2DS Models) - 256 GB Sunset Suite

**All 3DS & 2DS Models** • **Tested on Aqua Blue CTR-001** • **PowerShell + Python** • **MIT License**

[Luma3DS Guide](LUMA3DS_GUIDE.md) • [All 3DS/2DS Models Guide](ALL_MODELS_GUIDE.md) • [Custom Art Guide](CUSTOM_ART_GUIDE.md) • [Games Catalog](GAMES_CATALOG.md)

</div>

---

## Works on Every 3DS & 2DS Model
Built and tested on an **Aqua Blue Old Nintendo 3DS (CTR-001)**, and works identically across **Old 3DS XL (SPR-001)**, **Old 2DS (FTR-001)**, **New 3DS (KTR-001)**, **New 3DS XL (RED-001)**, and **New 2DS XL (JAN-001)**.

## Quick Start
1. Format 256 GB SD card to **FAT32 (64 KB clusters)** and install Boot9Strap + Luma3DS + GodMode9 + FBI + Anemone3DS.
2. Hold **SELECT+POWER**: Enable external FIRMs/modules, Enable game patching, and Splash.
3. Run .\scripts\deploy_3ds.ps1 on Windows, add your own legal backups, install .cias in **FBI**, apply badges in **Anemone3DS**, and run sync_ctrnand_failsafe + ackup_sysnand in **GodMode9**.

## Disclaimer
Contains zero copyrighted ROMs, BIOS files, keys, or commercial assets.


## Universal Zero-Data, Zero-Admin Console Streaming
See [ZERO_DATA_TRANSFER_METHODS.md](ZERO_DATA_TRANSFER_METHODS.md) and run `ZeroData-Universal-Streamer.ps1` (global alias `stream`) to deduplicate files by SHA-256 and stream them over an offline hotspot without Admin rights.







## Wireless Over-The-Air (OTA) Firmware & Homebrew Updates (`update`)
Update custom firmware and core receiver apps wirelessly over your local Wi-Fi or 2.4 GHz Windows Mobile Hotspot **without removing SD cards** and **without affecting installed games, saves, or themes**:

1. **Open the FTP receiver on your console:**
   - **Nintendo 3DS / 2DS:** Launch **ftpd** (port `5000`).
   - **Nintendo Switch:** Open **DBI** -> **Run FTP server** (port `6000`).
   - **PS Vita:** Open **VitaShell** and press **Select** (port `1337`).
2. **Run `update` in PowerShell:**
   ```powershell
   update                 # Auto-detects any active console on your hotspot/LAN and updates CFW
   update -Console 3DS    # Targets Nintendo 3DS (updates Luma3DS boot.firm & boot.3dsx)
   update -Console Switch # Targets Nintendo Switch (updates Atmosphere)
   update -Console Vita   # Targets PS Vita (stages latest VitaShell.vpk)
   ```
3. **Reboot the console:** Your games, save data, and Home Menu layout remain 100% untouched.

## High-Speed PC-Side Batch Loading (`fastload` — ~30–100+ MB/s)
Bypass slow handheld Wi-Fi chips for large game libraries by running `fastload` with your console's SD card or USB drive connected to your PC:
- **Nintendo 3DS / 2DS (`fastload -Platform 3DS`):** Uses `custom-install` on your PC CPU (~30 MB/s) + **3DSBank** (bypassing the 300-title Home Menu cap), followed by a 3-second `custom-install-finalize` run on the 3DS.
- **Nintendo Switch (`fastload -Platform Switch`):** Deduplicates and batch-stages `.nsp` / `.nsz` / `.xci` files for DBI.
- **Xbox Series X|S (`fastload -Platform Xbox`):** Unlocks external USB 3.1 NVMe SSDs via `icacls` (`S-1-15-2-1`) and stages ROMs/ISOs at full USB speed.
- **PS5 / PS4 / Vita / PSP / Retro (`fastload -Platform PlayStation` / `VitaPSP` / `RetroSD`):** Auto-formats and populates `packages/`, `vpk/`, `ISO/`, `DVD/`, `wbfs/`, and `Roms/`.
