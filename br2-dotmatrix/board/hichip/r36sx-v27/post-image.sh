#!/usr/bin/env bash
set -euo pipefail

BOARD_DIR="$(dirname "$0")"
BLOB_DIR="${BR2_EXTERNAL_DOTMATRIX_OS_PATH}/../blobs"
GENIMAGE_CFG="${BOARD_DIR}/genimage.cfg"
GENIMAGE_TMP="${BUILD_DIR}/genimage.tmp"

# Wrap MIPS vmlinux.bin into U-Boot uImage
mkimage -A mips -O linux -T kernel -C none \
    -a 0x80010000 -e 0x80010000 \
    -n "DotMatrix-OS-R36SX-V27" \
    -d "${BINARIES_DIR}/vmlinux.bin" "${BINARIES_DIR}/uImage"

# Use user-supplied stock blobs if present, otherwise generate CI placeholders
if [ -f "${BLOB_DIR}/boot_header.bin" ]; then
    cp "${BLOB_DIR}/boot_header.bin" "${BINARIES_DIR}/boot_header.bin"
else
    echo "WARNING: Using zeroed placeholder boot_header.bin (replace with stock 16MB header before flashing!)"
    dd if=/dev/zero of="${BINARIES_DIR}/boot_header.bin" bs=1M count=16 status=none
fi

if [ -f "${BLOB_DIR}/dtb.bin" ]; then
    cp "${BLOB_DIR}/dtb.bin" "${BINARIES_DIR}/dtb.bin"
else
    echo "WARNING: Using placeholder dtb.bin (replace with stock dtb.bin before flashing!)"
    touch "${BINARIES_DIR}/dtb.bin"
fi

rm -rf "${GENIMAGE_TMP}"
genimage \
    --rootpath "${TARGET_DIR}" \
    --tmppath "${GENIMAGE_TMP}" \
    --inputpath "${BINARIES_DIR}" \
    --outputpath "${BINARIES_DIR}" \
    --config "${GENIMAGE_CFG}"
