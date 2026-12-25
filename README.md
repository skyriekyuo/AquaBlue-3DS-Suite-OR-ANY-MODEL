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






