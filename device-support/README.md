# KT KM06-704H device definition provenance

The build imports the proposed upstream OpenWrt support patch from PR #27519:
https://github.com/openwrt/openwrt/pull/27519

The PR is closed and is not confirmed merged into OpenWrt main. `scripts/build.sh` downloads the PR patch and runs `git apply --check`; any mismatch stops the build. Do not replace the device with a similarly named Qualcomm or MT7621 profile.

The proposed DTS uses `kt,km06-704h`, MT7621 NAND, a read-only Bootloader partition, Config and Factory NVMEM cells, and a UBI region. Verify this against the exact hardware revision before flashing.
