#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
COMPOSE_FILE="$SCRIPT_DIR/windows10.yml"
ENV_FILE="$SCRIPT_DIR/.env"
DEFAULT_STORAGE_DIR="/workspaces/.pc-free-vm"
VIRTIO_DRIVER_ISO_URL="https://fedorapeople.org/groups/virt/virtio-win/direct-downloads/archive-virtio/virtio-win-0.1.302-1/virtio-win-0.1.302.iso"

if [[ ! -f "$COMPOSE_FILE" ]]; then
    echo "Error: windows10.yml was not found next to this script." >&2
    exit 1
fi

if ! command -v docker >/dev/null 2>&1; then
    echo "Error: Docker is required to create the Windows VM." >&2
    exit 1
fi

if [[ "$#" -gt 2 ]]; then
    echo "Usage: $0 [IDE|VIRTIO] [UEFI|BIOS]" >&2
    exit 2
fi

current_disk_type="${DISK_TYPE:-}"
current_boot_mode="${BOOT_MODE:-}"
vm_storage_dir="${VM_STORAGE_DIR:-}"
if [[ -z "$current_disk_type" && -f "$ENV_FILE" ]]; then
    current_disk_type="$(sed -n 's/^[[:space:]]*DISK_TYPE[[:space:]]*=[[:space:]]*//p' "$ENV_FILE" | tail -n 1)"
fi
if [[ -z "$current_boot_mode" && -f "$ENV_FILE" ]]; then
    current_boot_mode="$(sed -n 's/^[[:space:]]*BOOT_MODE[[:space:]]*=[[:space:]]*//p' "$ENV_FILE" | tail -n 1)"
fi
if [[ -z "$vm_storage_dir" && -f "$ENV_FILE" ]]; then
    vm_storage_dir="$(sed -n 's/^[[:space:]]*VM_STORAGE_DIR[[:space:]]*=[[:space:]]*//p' "$ENV_FILE" | tail -n 1)"
fi
vm_storage_dir="${vm_storage_dir:-$DEFAULT_STORAGE_DIR}"

if [[ "$#" -ge 1 ]]; then
    requested_disk_type="$1"
elif [[ -t 0 ]]; then
    default_choice="VIRTIO"
    case "${current_disk_type,,}" in
        ide) default_choice="IDE" ;;
        virtio|blk) default_choice="VIRTIO" ;;
    esac
    read -r -p "Disk type [IDE/VIRTIO] [$default_choice]: " requested_disk_type
    requested_disk_type="${requested_disk_type:-$default_choice}"
else
    requested_disk_type="${current_disk_type:-VIRTIO}"
fi

case "${requested_disk_type,,}" in
    ide)
        disk_type="ide"
        display_disk_type="IDE"
        ;;
    virtio|blk)
        disk_type="blk"
        display_disk_type="VIRTIO"
        ;;
    *)
        echo "Error: disk type must be IDE or VIRTIO." >&2
        exit 2
        ;;
esac

case "${current_boot_mode,,}" in
    windows|windows_plain|uefi|"" )
        current_firmware="UEFI"
        ;;
    windows_legacy|legacy|bios )
        current_firmware="BIOS"
        ;;
    *)
        echo "Error: unsupported saved BOOT_MODE '$current_boot_mode'." >&2
        exit 2
        ;;
esac

if [[ "$#" -eq 2 ]]; then
    requested_firmware="$2"
elif [[ -t 0 ]]; then
    read -r -p "Firmware [UEFI/BIOS] [$current_firmware]: " requested_firmware
    requested_firmware="${requested_firmware:-$current_firmware}"
else
    requested_firmware="$current_firmware"
fi

case "${requested_firmware,,}" in
    uefi)
        boot_mode="windows"
        display_firmware="UEFI"
        ;;
    bios|legacy)
        boot_mode="windows_legacy"
        display_firmware="BIOS"
        ;;
    *)
        echo "Error: firmware must be UEFI or BIOS." >&2
        exit 2
        ;;
esac

if [[ ( -f "$vm_storage_dir/data.img" || -f "$vm_storage_dir/data.qcow2" ) &&
    "$display_firmware" != "$current_firmware" ]]; then
    echo "Error: cannot switch firmware while the VM disk exists in $vm_storage_dir." >&2
    echo "Run ./DeleteWindowsVM.sh first; it removes VM state but keeps all ISO files." >&2
    exit 1
fi

tmp_env_file="$(mktemp "$SCRIPT_DIR/.env.XXXXXX")"
if [[ -f "$ENV_FILE" ]]; then
    awk -v disk_type="$disk_type" -v boot_mode="$boot_mode" -v storage_dir="$vm_storage_dir" '
        BEGIN { disk_updated = 0; boot_updated = 0; storage_updated = 0 }
        /^[[:space:]]*DISK_TYPE[[:space:]]*=/ {
            if (!disk_updated) {
                print "DISK_TYPE=" disk_type
                disk_updated = 1
            }
            next
        }
        /^[[:space:]]*BOOT_MODE[[:space:]]*=/ {
            if (!boot_updated) {
                print "BOOT_MODE=" boot_mode
                boot_updated = 1
            }
            next
        }
        /^[[:space:]]*VM_STORAGE_DIR[[:space:]]*=/ {
            if (!storage_updated) {
                print "VM_STORAGE_DIR=" storage_dir
                storage_updated = 1
            }
            next
        }
        { print }
        END {
            if (!disk_updated) print "DISK_TYPE=" disk_type
            if (!boot_updated) print "BOOT_MODE=" boot_mode
            if (!storage_updated) print "VM_STORAGE_DIR=" storage_dir
        }
    ' "$ENV_FILE" > "$tmp_env_file"
else
    printf 'DISK_TYPE=%s\nBOOT_MODE=%s\nVM_STORAGE_DIR=%s\n' \
        "$disk_type" "$boot_mode" "$vm_storage_dir" > "$tmp_env_file"
fi
mv "$tmp_env_file" "$ENV_FILE"
export DISK_TYPE="$disk_type"
export BOOT_MODE="$boot_mode"
export VM_STORAGE_DIR="$vm_storage_dir"

mkdir -p "$VM_STORAGE_DIR"

if [[ ! -s "$VM_STORAGE_DIR/drivers.iso" ]]; then
    if [[ -e "$VM_STORAGE_DIR/drivers.iso" && ! -f "$VM_STORAGE_DIR/drivers.iso" ]]; then
        echo "Error: $VM_STORAGE_DIR/drivers.iso exists but is not a regular file." >&2
        exit 1
    fi
    if ! command -v curl >/dev/null 2>&1; then
        echo "Error: curl is required to download the VirtIO driver DVD." >&2
        exit 1
    fi

    driver_iso_tmp="$(mktemp "$VM_STORAGE_DIR/.drivers.iso.XXXXXX")"
    echo "Downloading the VirtIO driver DVD..."
    if ! curl --fail --location --retry 3 --connect-timeout 20 \
        "$VIRTIO_DRIVER_ISO_URL" --output "$driver_iso_tmp"; then
        rm -f -- "$driver_iso_tmp"
        echo "Error: failed to download the VirtIO driver DVD." >&2
        exit 1
    fi
    if [[ ! -s "$driver_iso_tmp" ]]; then
        rm -f -- "$driver_iso_tmp"
        echo "Error: the downloaded VirtIO driver DVD is empty." >&2
        exit 1
    fi
    mv -- "$driver_iso_tmp" "$VM_STORAGE_DIR/drivers.iso"
fi

if ! command -v truncate >/dev/null 2>&1; then
    echo "Error: truncate is required to create the persistent USB disk images." >&2
    exit 1
fi
for usb_disk in usb-uas-1.img usb-uas-2.img usb-uas-3.img; do
    disk_path="$VM_STORAGE_DIR/$usb_disk"
    if [[ -e "$disk_path" ]]; then
        if [[ ! -f "$disk_path" ]]; then
            echo "Error: $disk_path exists but is not a regular file." >&2
            exit 1
        fi
        disk_size="$(stat -c '%s' -- "$disk_path")"
        if (( disk_size < 68719476736 )); then
            truncate -s 64G -- "$disk_path"
        fi
    else
        truncate -s 64G -- "$disk_path"
    fi
done

echo "Applying Windows 10 VM settings (disk: $display_disk_type, firmware: $display_firmware, setup: manual)..."
echo "Recreating the container while preserving VM data and ISOs in $VM_STORAGE_DIR."
docker compose --project-directory "$SCRIPT_DIR" -f "$COMPOSE_FILE" up \
    --build --detach --force-recreate

echo ""
echo "Windows VM is running."
docker compose --project-directory "$SCRIPT_DIR" -f "$COMPOSE_FILE" ps
echo ""
echo "Persistent VM storage: $VM_STORAGE_DIR"
echo "Web viewer: port 8006"
echo "RDP (clipboard enabled by the RDP client): port 3389"
echo "To watch logs: docker logs -f windows"
