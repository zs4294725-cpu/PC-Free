# PC-Free - Windows 10 in GitHub Codespaces | Run Windows 10 Free in Browser

Run a complete Windows 10 environment in your browser using Docker and GitHub Codespaces. Free, fast, and no installation required.

[![GitHub stars](https://img.shields.io/github/stars/jephersonRD/pc-free?style=social)](https://github.com/jephersonRD/pc-free/stargazers)
[![GitHub forks](https://img.shields.io/github/forks/jephersonRD/pc-free?style=social)](https://github.com/jephersonRD/pc-free/network/members)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Docker](https://img.shields.io/badge/docker-%230db7ed.svg?style=flat&logo=docker&logoColor=white)](https://www.docker.com/)
[![Windows 10](https://img.shields.io/badge/Windows-10-0078D6?style=flat&logo=windows&logoColor=white)](https://www.microsoft.com/windows)

**[🇪🇸 Español](#español)** • **[🚀 Quick Start](#quick-start-run-windows-10-in-5-minutes)** • **[📖 Documentation](#documentation)** • **[🐛 Report Bug](https://github.com/jephersonRD/pc-free/issues)**

![Windows 10 Desktop in Browser](./images/windows10-desktop.png)

---

## What is PC-Free?

PC-Free is an open-source project that lets you run Windows 10 directly in your web browser using GitHub Codespaces and Docker. No local installation, no powerful hardware required, completely free.

### Key Benefits

- ✅ **100% Free** - No hidden costs or subscriptions
- ✅ **Browser-Based** - Access Windows from any device
- ✅ **5-Minute Setup** - Deploy Windows 10 in minutes
- ✅ **No PC Required** - Run Windows without owning a Windows PC
- ✅ **Docker Container** - Isolated, secure, and portable
- ✅ **Persistent Data** - Your files and apps survive restarts
- ✅ **Open Source** - MIT licensed, community-driven

---

## Table of Contents

- [Features](#features)
- [Use Cases](#use-cases---when-to-use-pc-free)
- [Quick Start](#quick-start-run-windows-10-in-5-minutes)
- [System Requirements](#system-requirements)
- [Installation Guide](#guía-rápida)
- [Usage Instructions](#usage-instructions)
- [Configuration Options](#configuration-options)
- [FAQ](#frequently-asked-questions-faq)
- [Troubleshooting](#troubleshooting-common-issues)
- [Contributing](#contributing)
- [License](#license)

---



## Comparison: PC-Free vs Alternatives

Compare PC-Free with other Windows cloud solutions:

| Feature | PC-Free | Azure Virtual Desktop | AWS WorkSpaces | Local VM |
|---------|---------|----------------------|----------------|----------|
| **Monthly Cost** | ✅ $0 (Free) | ❌ $31-100+ | ❌ $25-75+ | ✅ $0 (Free) |
| **Setup Time** | ⚡ 5 minutes | ⏱️ 30+ minutes | ⏱️ 30+ minutes | ⏱️ 15-30 minutes |
| **Hardware Required** | ✅ None | ✅ None | ✅ None | ❌ Powerful PC needed |
| **Browser Access** | ✅ Yes | ✅ Yes | ✅ Yes | ⚠️ Limited |
| **Open Source** | ✅ Yes | ❌ No | ❌ No | ⚠️ Partial |
| **Data Persistence** | ✅ Yes | ✅ Yes | ✅ Yes | ✅ Yes |

---

## Quick Start: Run Windows 10 in 5 Minutes

### Method 1: One-Click GitHub Codespaces (Recommended)

The fastest way to get Windows 10 running in your browser:

1. **Fork this repository** - Click "Fork" button at top right
2. **Open Codespace** - Click "Code" → "Codespaces" → "Create codespace on main"
3. **Wait for setup** - Environment loads automatically (~2 minutes)
4. **Follow the Guía Rápida below**

### Method 2: Manual Docker Setup

For local Docker installation, see the complete guide below.

---

## Guía Rápida

### 1️⃣ Verifica el almacenamiento disponible

```bash
df -h
```

Escoge la partición con más espacio libre.

### 2️⃣ Crea la carpeta de datos para Docker

```bash
sudo mkdir -p /tmp/docker-data
```

### 3️⃣ Configura Docker

Edita el archivo:

```bash
sudo nano /etc/docker/daemon.json
```

Agrega:

```json
{
  "data-root": "/tmp/docker-data"
}
```

### 4️⃣ Reinicia tu Codespace

Para aplicar los cambios de configuración.

### 5️⃣ Verifica Docker

```bash
docker info
```

Asegúrate de que `Docker Root Dir` sea `/tmp/docker-data`.

---

## 🧱 Archivo `windows10.yml`

```yaml
# Antes de ejecutar docker-compose up, ejecuta:
# bash check_github_follow.sh || exit 1
# Si no sigues a https://github.com/jephersonRD, el entorno no se iniciará.
services:
  windows:
    image: dockurr/windows
    container_name: windows
    environment:
      VERSION: "10"
      USERNAME: ${WINDOWS_USERNAME}
      PASSWORD: ${WINDOWS_PASSWORD}
      RAM_SIZE: "10G"
      CPU_CORES: "4"
    cap_add:
      - NET_ADMIN
    ports:
      - "8006:8006"
      - "3389:3389/tcp"
    volumes:
      - /tmp/docker-data:/mnt/disco1
      - windows-data:/mnt/windows-data
    devices:
      - "/dev/kvm:/dev/kvm"
      - "/dev/net/tun:/dev/net/tun"
    stop_grace_period: 2m
    restart: always

volumes:
  windows-data:
```

---

## 🗝️ Archivo `.env`

```ini
WINDOWS_USERNAME=YourUsername
WINDOWS_PASSWORD=YourPassword
GITHUB_USER=YourGitHubUsername
```

### 🛑 Agrega este archivo a tu `.gitignore`:

```bash
echo ".env" >> .gitignore
```

---

## ▶️ Inicia el contenedor

### Iniciar por primera vez

```bash
docker-compose -f windows10.yml up
```

### 🔌 Apagar la PC

```bash
docker stop windows
```

---

## System Requirements

### For GitHub Codespaces (Recommended)

- GitHub account (free tier supported)
- Modern web browser (Chrome 90+, Firefox 88+, Edge 90+, Safari 14+)
- 10GB+ available Codespace storage
- Stable internet connection (2 Mbps+ recommended)

### For Local Docker Installation

- Docker Engine 20.10 or higher
- 20GB+ free disk space
- 8GB+ RAM (16GB recommended)
- KVM support (Linux hosts) or Hyper-V (Windows hosts)
- Operating System: Linux, macOS, or Windows 10/11 Pro

---

## Usage Instructions

### Start Windows Environment

Start the Windows container:

```bash
docker-compose -f windows10.yml up -d
```

### Stop Windows Environment

Stop the Windows container gracefully:

```bash
docker stop windows
```

### Restart Windows

Restart the container (useful after freezes):

```bash
docker restart windows
```

### View Container Logs

Monitor Windows container activity:

```bash
docker logs -f windows
```

Press Ctrl+C to exit log view.

### Complete Removal

Remove the VM container and its generated disk/state while retaining the
downloaded installation media:

```bash
./DeleteWindowsVM.sh
```

Downloaded ISOs remain in the configured storage directory. Running
`./CreateWindowsVM.sh` afterwards creates a fresh Windows installation.

---

## Configuration Options

### Customize System Resources

Edit `windows10.yml` to adjust resources:

```yaml
environment:
  VERSION: "10"              # Windows version (10 or 11)
  RAM_SIZE: "10G"           # RAM allocation
  CPU_CORES: "4"            # CPU core count
  DISK_SIZE: "64G"          # Virtual disk size
  USERNAME: ${WINDOWS_USERNAME}
  PASSWORD: ${WINDOWS_PASSWORD}
```

### Switch to Windows 11

Change Windows version in environment:

```yaml
environment:
  VERSION: "11"  # Windows 11
```

### Enable RDP Access

RDP is exposed on TCP and UDP port 3389. Connect with a Remote Desktop client
for automatic clipboard sharing. In noVNC, open **Settings**, enable
**Clipboard sharing**, and allow clipboard access when your browser prompts;
then Ctrl+C and Ctrl+V synchronize text between the host and guest. The setting
is remembered in that browser profile. If browser clipboard permissions are
unavailable, use the manual Clipboard panel:

- **Host to Windows:** Copy text on the host, open the noVNC Clipboard panel,
  paste into its text box, and select **Send**.
- **Windows to host:** Copy text in Windows, open the panel, select the
  received text, and copy it from the browser.

The panel transfers text manually and remains available as a fallback.

In a supported secure browser context, noVNC requests a screen wake lock while
the viewer is visible and connected, and releases it when the tab is hidden or
disconnected. This keeps the viewing device awake; it does not change Windows
power settings.
The noVNC WebSocket proxy also allows long idle periods without timing out.
Frame presentation depends on the guest display mode and the browser/device
refresh rate; the VNC connection does not enforce a fixed FPS.
Lossy VNC compression is enabled to reduce display-update bandwidth, with a
small image-quality tradeoff.

```yaml
ports:
  - "8006:8006"    # Web interface (noVNC)
  - "3389:3389/tcp"
  - "3389:3389/udp"
```

Connect using RDP client: `localhost:3389`

### Persist VM data and keep installation media

The Compose file stores the VM disk, firmware state, and installation media in
`/workspaces/.pc-free-vm` (mounted at `/storage`). This is outside the Git
repository but on the persistent Codespaces workspace filesystem. The installer
ISO is kept after setup. Recreating the VM container does not erase this
directory. Set `VM_STORAGE_DIR` in `.env` to override the location.

The primary VM disk defaults to dynamically allocated QCOW2. Existing raw
`.img` disks remain supported. QCOW2 data compressed during offline conversion
stays compressed; new guest writes are allocated sparsely but are not
automatically compressed.

Codespaces workspace capacity depends on the selected machine type. Check that
the available persistent storage is large enough for the Windows disk and any
USB disks before creating or running the VM; those sparse disk images grow as
data is written.

Windows Setup is configured for manual installation. The VM will not use an
unattended answer file to choose or format the Windows disk; review the target
disk and its partitions carefully in Windows Setup. Manual setup does not
protect data if you choose to delete or format a partition. While setup is
unfinished, restarting the VM preserves its existing disk and setup state.

Run the creation script to apply the Compose settings and recreate the
container without deleting VM data:

```bash
./CreateWindowsVM.sh
```

Choose `IDE` or `VIRTIO` when prompted, or specify it directly:

```bash
./CreateWindowsVM.sh IDE
./CreateWindowsVM.sh VIRTIO
```

Choose `UEFI` or `BIOS` at the second prompt, or pass it as the second
argument:

```bash
./CreateWindowsVM.sh VIRTIO UEFI
./CreateWindowsVM.sh IDE BIOS
```

The disk type, firmware mode, and storage path are saved in the ignored local
`.env` file and reused next time. Changing firmware requires deleting the
existing VM disk first. BIOS mode uses a legacy MBR partition layout;
UEFI mode uses the standard GPT layout.

The VM also has three persistent 64 GB USB 3.0 SuperSpeed (5 Gbps) mass-storage
drives using the standard USB storage protocol, not UAS. Their existing backing
images (`usb-uas-1.img` through `usb-uas-3.img`) keep their legacy filenames so
their data is preserved. The VM also has a VirtIO driver DVD
(`drivers.iso`). The creation script creates missing drive images and
downloads the VirtIO driver ISO into the configured storage directory.
The Windows setup scripts configure the built-in UASPStor and USBSTOR drivers;
these USB devices use USBSTOR, not UASPStor.
The blank USB disks are not initialized automatically. To use them as volumes,
initialize each in Windows Disk Management, choose GPT, then create a partition
and format it as NTFS. Do not initialize a disk that contains data you need.
The existing Windows installer DVD remains attached as well. In Windows
PE, run `WinPE-Setup.cmd` from the `SETUP` volume. It loads the VirtIO storage
drivers into WinPE and, when an offline Windows installation is present, uses
DISM to add the drivers, copies the PC-Free setup scripts into it, and applies
the machine and default-user registry settings from the install scripts. If
using other installation media, keep `WinPE-Setup.cmd`, `SetupComplete.cmd`,
`install.bat`, and `FirstLogin.bat` together on a writable USB drive.
At Windows Setup, press **Shift+F10**, use `diskpart` then `list volume` to
find the `SETUP` drive letter, exit DiskPart, and run
`<drive>:\WinPE-Setup.cmd` (for example, `E:\WinPE-Setup.cmd`).
`install.bat` also sets the Windows Boot Manager timeout to 20 seconds.
`FirstLogin.bat` and WinPE set `CursorSuppression=0` for the user profile;
verbose status and Explorer startup delay are already set by the install
scripts.

Delete the VM and its generated disk/state while retaining all ISO files:

```bash
./DeleteWindowsVM.sh
```

Confirm by typing `DELETE`; for non-interactive use, pass `--yes`. Then run
`./CreateWindowsVM.sh` to create a fresh VM.

The Windows image is built from the upstream `dockurr/windows` image with a
small hook so `scripts/SetupComplete.cmd` runs during Windows SetupComplete.
That hook calls the staged `install.bat` as SYSTEM, logs to
`C:\OEM\SetupComplete.log`, and schedules `FirstLogin.bat` to run once at the
first user logon. `FirstLogin.bat` is idempotent and applies per-user settings,
including the visible taskbar search box. The first
Windows specialize pass and first logon also retry
`%SystemRoot%\Setup\Scripts\SetupComplete.cmd` if SetupComplete was skipped;
the install script is idempotent, so these retries are safe. If the hook was
not staged there, first logon records that in
`%SystemRoot%\Temp\PC-Free-SetupComplete-missing.log`. The
Windows 10 first-logon script also retries `FirstLogin.bat` after SetupComplete.
The install and first-logon
scripts keep UAC enabled with standard administrator prompts. If FirstLogin
is not staged, first logon records that in
`%SystemRoot%\Temp\PC-Free-FirstLogin-missing.log`.
For manual Windows Setup, use this VM's generated installation media; the
SetupComplete hook is staged on that media.
If SetupComplete was skipped, run
`%SystemRoot%\Setup\Scripts\SetupComplete.cmd` as an administrator to apply
the same settings manually.

The VIRTIO choice maps to the image's `blk` disk type. Audio streaming is
enabled in the VM configuration; in noVNC, enable **Settings → Advanced →
Audio** once for that browser profile. When returning to the visible VNC tab,
the audio context resumes automatically if the browser suspended it. The
viewer stores preferences in the browser.

### Adjust Performance Settings

For slower systems, reduce resource allocation:

```yaml
environment:
  RAM_SIZE: "6G"     # Minimum for Windows 10
  CPU_CORES: "2"     # Minimum cores
```

---

## Screenshots

### Windows 10 Desktop Interface
![Windows 10 Desktop](./images/windows10-desktop.png)

### Windows 11 Alternative
![Windows 11 About](./images/windows11-about.png)

### Browser-Based Access
![Browser Interface](./images/browser-interface.png)

---

## Frequently Asked Questions (FAQ)

### How long does Windows take to boot?

- **Initial boot**: 5-10 minutes (downloading Windows image)
- **Subsequent boots**: 2-3 minutes

### Can I install additional software?

Yes! You have full administrator access. Installed software persists in Docker volumes between restarts.

### Does this work on GitHub free tier?

Yes! GitHub free tier includes 60 hours/month of Codespaces, which is sufficient for regular testing and development work.

### Can I use this for gaming?

Limited. Codespaces don't have GPU acceleration. Light, older games may work, but modern 3D games won't run well.

### Is this legal to use?

Yes, provided you have a valid Windows license. This uses official Windows installation methods. Check Microsoft's licensing terms for your use case.

### How secure is this setup?

Your Windows environment runs in an isolated Docker container within your private GitHub Codespace. Only you have access unless you share the Codespace link.

### Can I access my files from outside?

Yes, files stored in Docker volumes persist between sessions. You can also mount external volumes or use cloud storage within Windows.

### What internet speed do I need?

Minimum 2 Mbps for basic usage. 5+ Mbps recommended for smooth experience. Initial setup requires downloading ~4GB Windows image.

---

## Troubleshooting Common Issues

### Windows Container Won't Start

Check Docker logs for errors:

```bash
docker logs windows
```

Verify KVM access (Linux):

```bash
ls -la /dev/kvm
```

### Slow Performance Issues

1. Reduce RAM allocation to 6G
2. Reduce CPU cores to 2
3. Close other resource-intensive Codespace apps
4. Check Codespace resource usage

### Cannot Access Port 8006

1. Go to "Ports" tab in Codespace
2. Make port 8006 visibility "Public"
3. Click globe icon to open in browser
4. Check firewall settings if on local Docker

### Storage Full Error

Clean Docker cache and unused images:

```bash
# Remove unused Docker data
docker system prune -a

# Check available space
df -h
```

### Container Keeps Restarting

Check if KVM is available:

```bash
# Linux
ls -l /dev/kvm

# If not available, may need to enable KVM in BIOS
```

### Black Screen After Login

1. Wait 2-3 minutes for desktop to load
2. Try refreshing browser
3. Check if container is still running: `docker ps`
4. Restart container: `docker restart windows`

---

## Roadmap - Upcoming Features

- [x] Windows 10 support
- [x] Docker Compose setup
- [x] Web interface (noVNC)
- [x] Persistent storage volumes
- [x] Windows 11 support
- [ ] One-click installer script
- [ ] GPU passthrough (local Docker)
- [ ] Audio support improvement
- [ ] Clipboard synchronization
- [ ] Pre-configured Windows templates
- [ ] Multiple Windows instances
- [ ] Automated backup system
- [ ] Performance optimization guide

[Vote for features →](https://github.com/jephersonRD/pc-free/discussions)

---

## Contributing

Contributions are welcome! Help improve PC-Free:

1. **Fork** the project repository
2. **Create** feature branch: `git checkout -b feature/AmazingFeature`
3. **Commit** changes: `git commit -m 'Add AmazingFeature'`
4. **Push** to branch: `git push origin feature/AmazingFeature`
5. **Open** a Pull Request

See [CONTRIBUTING.md](CONTRIBUTING.md) for detailed guidelines.

### Ways to Contribute

- 🐛 Report bugs and issues
- 💡 Suggest new features
- 📝 Improve documentation
- 🔧 Submit bug fixes
- ⭐ Star and share the project

---

## Community & Support

- 💬 [GitHub Discussions](https://github.com/jephersonRD/pc-free/discussions) - Ask questions
- 🐛 [Issue Tracker](https://github.com/jephersonRD/pc-free/issues) - Report bugs
- ⭐ [Star this repo](https://github.com/jephersonRD/pc-free) - Show support
- 👤 Follow [@jephersonRD](https://github.com/jephersonRD) for updates

---

## Documentation

- 📖 [Full Documentation](https://github.com/jephersonRD/pc-free/wiki)
- 🚀 [Advanced Setup Guide](https://github.com/jephersonRD/pc-free/wiki/Advanced-Setup)
- 🔧 [Troubleshooting Guide](https://github.com/jephersonRD/pc-free/wiki/Troubleshooting)
- 🎯 [Best Practices](https://github.com/jephersonRD/pc-free/wiki/Best-Practices)

---

## License

Distributed under the MIT License. See [LICENSE](LICENSE) file for more information.

---

## Acknowledgments

Special thanks to:

- [dockurr/windows](https://github.com/dockurr/windows) - Docker Windows image
- [GitHub Codespaces](https://github.com/features/codespaces) - Cloud development environment
- All our [amazing contributors](https://github.com/jephersonRD/pc-free/graphs/contributors)

---

## Support the Project

If PC-Free helped you, consider:

- ⭐ **Starring** this repository
- 🐦 **Sharing** on social media
- 📝 **Writing** a blog post about it
- 🤝 **Contributing** code or documentation

---

## 🇪🇸 Español

### Inicio Rápido en Español

1. Haz fork del repositorio
2. Abre en Codespace
3. Sigue la Guía Rápida arriba
4. Accede al puerto 8006

[Ver documentación completa →](https://github.com/jephersonRD/pc-free/wiki)

---

<div align="center">

**⭐ Star this repo if you found it helpful!**

Made with ❤️ for developers who need Windows without owning a PC

[⬆ Back to top](#pc-free---windows-10-in-github-codespaces--run-windows-10-free-in-browser)

</div>
