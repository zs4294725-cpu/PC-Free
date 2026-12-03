#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
COMPOSE_FILE="$SCRIPT_DIR/windows10.yml"
ENV_FILE="$SCRIPT_DIR/.env"
VM_STORAGE_DIR="${VM_STORAGE_DIR:-}"
if [[ -z "$VM_STORAGE_DIR" && -f "$ENV_FILE" ]]; then
    VM_STORAGE_DIR="$(sed -n 's/^[[:space:]]*VM_STORAGE_DIR[[:space:]]*=[[:space:]]*//p' "$ENV_FILE" | tail -n 1)"
fi
VM_STORAGE_DIR="${VM_STORAGE_DIR:-/workspaces/.pc-free-vm}"

if [[ "$#" -gt 1 || ( "$#" -eq 1 && "$1" != "--yes" ) ]]; then
    echo "Usage: $0 [--yes]" >&2
    exit 2
fi

if [[ "$#" -eq 0 ]]; then
    if [[ ! -t 0 ]]; then
        echo "Error: pass --yes to delete the VM without an interactive confirmation." >&2
        exit 2
    fi

    read -r -p "This stops Windows and deletes its VM disk. All ISOs will be kept. Type DELETE to continue: " confirmation
    if [[ "$confirmation" != "DELETE" ]]; then
        echo "Cancelled; VM and disk were left unchanged."
        exit 0
    fi
fi

if [[ ! -f "$COMPOSE_FILE" ]]; then
    echo "Error: windows10.yml was not found next to this script." >&2
    exit 1
fi
if ! command -v docker >/dev/null 2>&1; then
    echo "Error: Docker is required to remove the Windows VM." >&2
    exit 1
fi

echo "Stopping and removing the Windows VM container..."
docker compose --project-directory "$SCRIPT_DIR" -f "$COMPOSE_FILE" down

echo ""
echo "Removing VM disks and firmware state. ISO files will be preserved."
for vm_file in \
    data.img data.qcow2 setup.img \
    usb-uas-1.img usb-uas-2.img usb-uas-3.img \
    windows.rom windows.vars windows.tpm \
    windows_secure.rom windows_secure.vars windows_secure.tpm \
    windows_legacy.rom windows_legacy.vars windows_legacy.tpm \
    windows_plain.rom windows_plain.vars windows_plain.tpm \
    windows.base windows.mac windows.ver windows.boot \
    windows.tmp windows_secure.tmp windows_legacy.tmp windows_plain.tmp
do
    if [[ -f "$VM_STORAGE_DIR/$vm_file" ]]; then
        rm -- "$VM_STORAGE_DIR/$vm_file"
    fi
done

echo ""
echo "VM container and disk removed. VM storage and preserved ISO files are in:"
echo "$VM_STORAGE_DIR"
echo "Run ./CreateWindowsVM.sh [IDE|VIRTIO] [UEFI|BIOS] to create a new VM."
