#!/usr/bin/env bash
set -euo pipefail

if [ $# -lt 1 ]; then
    echo "Usage: $0 <path_to_stock_r36sx_sd_backup.img|.7z|directory>"
    exit 1
fi

INPUT_PATH="$1"
if [ ! -e "${INPUT_PATH}" ]; then
    echo "Error: Path not found: ${INPUT_PATH}" >&2
    exit 1
fi

mkdir -p blobs
WORK_DIR=$(mktemp -d)
MNT_DIR=$(mktemp -d)

cleanup() {
    if mountpoint -q "${MNT_DIR}" 2>/dev/null; then
        sudo umount "${MNT_DIR}" || true
    fi
    rm -rf "${MNT_DIR}" "${WORK_DIR}"
}
trap cleanup EXIT

extract_from_img() {
    local img_path="$1"

    echo "[1/2] Extracting 16MB U-Boot / SPL header from disk image..."
    dd if="${img_path}" of=blobs/boot_header.bin bs=1M count=16 status=progress

    echo "[2/2] Extracting DTB from FAT boot partition..."
    local offset
    offset=$(fdisk -l "${img_path}" | awk '/FAT|W95/ {print $2 * 512; exit}')
    if [ -z "${offset}" ]; then
        echo "Warning: Could not find FAT boot partition offset in ${img_path}" >&2
        return 0
    fi

    sudo mount -o loop,offset="${offset}" "${img_path}" "${MNT_DIR}"
    if compgen -G "${MNT_DIR}/*.dtb" >/dev/null; then
        cp "${MNT_DIR}"/*.dtb blobs/dtb.bin
        echo "Copied standalone .dtb to blobs/dtb.bin"
    else
        echo "No standalone .dtb found (may be appended to uImage)"
    fi
}

extract_from_tree() {
    local tree_dir="$1"

    echo "[1/2] Checking extracted/directory contents for bootloader or header..."
    local boot_cand
    boot_cand=$(find "${tree_dir}" -type f \( -iname "*uboot*.bin" -o -iname "*u-boot*.bin" -o -iname "*spl*.bin" -o -iname "*boot*.bin" \) | head -n 1 || true)
    if [ -n "${boot_cand}" ]; then
        dd if="${boot_cand}" of=blobs/boot_header.bin bs=1M count=16 conv=sync status=progress
        echo "Built blobs/boot_header.bin from ${boot_cand}"
    else
        echo "No raw SD boot sectors/bootloader in archive; creating 16MB placeholder blobs/boot_header.bin"
        dd if=/dev/zero of=blobs/boot_header.bin bs=1M count=16 status=none
    fi

    echo "[2/2] Searching for .dtb files..."
    local dtb_cand
    dtb_cand=$(find "${tree_dir}" -type f -iname "*.dtb" | head -n 1 || true)
    if [ -n "${dtb_cand}" ]; then
        cp "${dtb_cand}" blobs/dtb.bin
        echo "Copied ${dtb_cand} to blobs/dtb.bin"
    else
        echo "No .dtb file found in archive (may be appended to uImage or inside raw SD sectors)"
    fi
}

if [ -d "${INPUT_PATH}" ]; then
    SOURCE_DIR="${INPUT_PATH}"
else
    case "${INPUT_PATH,,}" in
        *.7z)
            if command -v 7z >/dev/null 2>&1; then
                7z x -y -o"${WORK_DIR}" "${INPUT_PATH}" >/dev/null
            elif command -v 7zz >/dev/null 2>&1; then
                7zz x -y -o"${WORK_DIR}" "${INPUT_PATH}" >/dev/null
            else
                echo "Error: Install '7zip' or 'p7zip-full' to extract .7z archives." >&2
                exit 1
            fi
            SOURCE_DIR="${WORK_DIR}"
            ;;
        *)
            extract_from_img "${INPUT_PATH}"
            echo "Done! Blobs saved in ./blobs/"
            exit 0
            ;;
    esac
fi

STOCK_IMG=$(find "${SOURCE_DIR}" -type f -iname "*.img" | head -n 1 || true)
if [ -n "${STOCK_IMG}" ]; then
    extract_from_img "${STOCK_IMG}"
else
    extract_from_tree "${SOURCE_DIR}"
fi

echo "Done! Blobs saved in ./blobs/"