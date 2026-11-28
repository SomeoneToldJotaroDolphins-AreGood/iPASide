<div align="center">

<img src="docs/brand/icon.png" alt="iPASide" width="128" height="128">

# iPASide (Linux & Windows Fork)

**Sideload iOS apps onto your iPhone or iPad from Linux or Windows with just your Apple ID.**

No jailbreak. No paid developer account. No closed-source middleman. Zero telemetry.

[![Fork](https://img.shields.io/badge/fork%20of-pwnapplehat%2FiPASide-364152?style=for-the-badge)](https://github.com/pwnapplehat/iPASide)
[![Linux](https://img.shields.io/badge/Linux-x86__64%20AppImage-2872D4?style=for-the-badge)](#linux-appimage--gear-lever)
[![Windows](https://img.shields.io/badge/Windows%2010%2F11-64--bit-1B64C4?style=for-the-badge)](#windows)
[![License](https://img.shields.io/badge/license-MIT-475569?style=for-the-badge)](LICENSE)
[![CI](https://img.shields.io/github/actions/workflow/status/SomeoneToldJotaroDolphins-AreGood/iPASide/ci.yml?branch=main&style=for-the-badge&label=CI)](https://github.com/SomeoneToldJotaroDolphins-AreGood/iPASide/actions/workflows/ci.yml)

*Fork of [`pwnapplehat/iPASide`](https://github.com/pwnapplehat/iPASide) adding a native Linux port, portable x86_64 AppImage builds, and a clean utilitarian desktop UI.*

</div>

---

## What's New in This Fork (Linux Port)

This fork extends [`pwnapplehat/iPASide`](https://github.com/pwnapplehat/iPASide) for Linux iOS sideloading alongside the existing Windows support:

- **Native Linux Flutter + Python Engine**:
  - Talks directly to **`usbmuxd`** over USB and **Avahi** (`_apple-mobdev2._tcp`) over Wi-Fi, with automatic `pymobiledevice3` pair-record reading when `/var/lib/lockdown` is restricted to root/`usbmuxd`.
  - Handles on-demand `usbmuxd` (`udev` / `systemd`) status cleanly and supports starting the service via `pkexec systemctl start usbmuxd` when stopped.
  - Uses native Linux file/folder dialogs (`zenity` with `kdialog` fallback), `xdg-open` URL launching, XDG data directories (`$XDG_DATA_HOME/iPASide` / `~/.local/share/iPASide`) with `0700` permissions on session/signing directories, `flock`-style single-instance locking, and `prctl(PR_SET_PDEATHSIG)` engine cleanup.
  - Schedules daily background auto-refresh via a per-user `systemd --user` timer (`ipaside-autorefresh.timer`) catching up missed runs (`Persistent=true`).
- **Standalone x86_64 AppImage**: Bundles the Flutter GTK release binary plus a self-contained Python 3.12 runtime and pure-Python Mach-O/CMS signer (`packaging/build-engine.sh` & `packaging/build-appimage.sh`) — no system Python or external `zsign` required. Also supports in-place AppImage self-updates verified against `SHA256SUMS.txt`.
- **UI Refurbish**: Flat graphite dark theme and crisp paper light theme with steel-cobalt accents, compact `Overview` header bar, tabular monospace figures, left-accent sidebar navigation, crisp 1px borders, and regenerated graphite/cobalt icons.

## Get Started

### Linux (AppImage / Gear Lever)

**1. Install runtime system dependencies** so Linux can communicate with iOS devices over USB (`usbmuxd`), discover devices over Wi-Fi (`avahi`), and open native file dialogs (`zenity` or `kdialog`):

```bash
# Fedora / RHEL
sudo dnf install usbmuxd avahi zenity

# Ubuntu / Debian
sudo apt install usbmuxd avahi-daemon zenity

# Arch Linux
sudo pacman -S usbmuxd avahi zenity
```

> **Note on `usbmuxd`:** On most Linux distributions (`udev` rule `39-usbmuxd.rules`), `usbmuxd` stays stopped until an iPhone is plugged in via a data-capable USB cable. Once plugged in and unlocked, `usbmuxd` starts automatically. To start it manually beforehand (for example, for Wi-Fi detection), run `sudo systemctl start usbmuxd`.

**2. Run the AppImage** (directly or integrated with **Gear Lever** / your app launcher):

```bash
chmod +x iPASide-*-x86_64.AppImage
./iPASide-*-x86_64.AppImage
```

Or integrate via Gear Lever CLI:

```bash
flatpak run it.mijorus.gearlever --integrate path/to/iPASide-*-x86_64.AppImage --replace -y
```

### Windows

**1. Install iPASide.** Download the installer from the
[latest release](https://github.com/SomeoneToldJotaroDolphins-AreGood/iPASide/releases/latest) and run it (per-user install, no admin required).

You also need Apple's **[Apple Devices](https://apps.microsoft.com/detail/9np83lwlpz9k)** app (or iTunes) so Windows can reach your iPhone over USB.

> **Windows SmartScreen note:** Unsigned installers trigger *"Windows protected your PC"*. Every build script is in `packaging/` if you prefer building from source.

### First Sideload (Linux & Windows)

1. **Sign in** with your Apple ID and enter the two-factor code sent to your trusted device. Using a spare/dedicated Apple ID rather than your primary one is good practice for any third-party sideloader.
2. **Plug in your iPhone**, unlock it, and tap **Trust**.
3. **Sideload**: Open **Sideload**, drop an `.ipa` (plus any `.deb`/`.dylib` tweaks if needed), and click **Sideload to iPhone**.
4. **Trust the certificate on iOS**: On your iPhone, open **Settings ▸ General ▸ VPN & Device Management** and trust your Apple ID developer profile (plus enable **Developer Mode** under Privacy & Security on iOS 16+ if prompted).
5. **Turn on Auto-Refresh** in **Settings** so your 7-day free signatures are renewed daily in the background before they expire.

---

## Security, Privacy & Telemetry

A full source-level audit was performed on upstream `pwnapplehat/iPASide` and on every Linux change in this fork:

- **Zero telemetry or analytics:** There is no iPASide backend server, no analytics SDK, no crash reporter, and no background phone-home tracking anywhere in either `src/iPASide.Engine` or `src/iPASide.Flutter`.
- **Apple credentials protection:**
  - Your Apple ID email/password goes **only** to Apple (`https://gsa.apple.com` via SRP-6a GrandSlam and `https://developerservices2.apple.com`), with strict TLS verification enforced using `certifi` plus a pinned Apple Root CA (`src/iPASide.Engine/ipaside_engine/certs/apple_gsa_ca.pem`).
  - Passwords are **never saved to disk**, **never logged**, and **never passed on command-line arguments** (passed between Flutter and the engine over stdin JSON / ephemeral worker environment variables, and stripped from child environments).
  - Session tokens, signing certificates, and pairing directories on Linux are created with strict owner-only (`0700`) permissions.
- **Exhaustive list of all outbound network endpoints in the codebase:**

| Endpoint | Purpose | When called | Data sent |
|---|---|---|---|
| `https://gsa.apple.com` | Apple ID SRP-6a authentication & provisioning bag | Sign-in / token refresh | Apple ID + SRP-6a proof + 2FA code |
| `https://developerservices2.apple.com` | Certificates, App IDs, Devices, Provisioning Profiles | Sideload / refresh / Account tab | Apple session token, device UDID, bundle IDs |
| `https://mac-ani.jkcoxson.com`<br>`https://new.ani.sidestore.io`<br>`https://ani3.stikstore.app` | Mac v3 Anisette header generation *(community servers — overridable via `IPASIDE_ANISETTE_SERVER=https://...`)* | Apple ID login | Client IP & random provisioning UUID only — **never** Apple ID, password, 2FA code, tokens, or pairing files |
| `https://api.github.com/repos/SomeoneToldJotaroDolphins-AreGood/iPASide/releases/latest` | Read-only app update check | Startup / Settings check | Standard `User-Agent` only; updates require `SHA256SUMS.txt` match and user click |
| `https://api.github.com/repos/LiveContainer/LiveContainer/releases/latest` | Fetch latest LiveContainer IPA | **Only** when clicking setup/update in **LiveContainer** | Standard HTTPS GET |
| `https://api.github.com/repos/opa334/Dopamine/releases/latest`<br>`https://raw.githubusercontent.com/pwnapplehat/iPASide/main/compat/dopamine.json` | Check Dopamine iOS compatibility & fetch IPA | **Only** when opening **Jailbreak** / installing Dopamine | Standard HTTPS GET |
| `https://www.apple.com/itunes/download/win64` | Windows iTunes installer (Authenticode-verified against Apple Inc.) | **Only** on Windows when missing AMDS & clicking **Install iTunes** | Standard HTTPS GET |
| `https://anisette.dl.mikealmel.ooo/libs?arch=arm64-v8a` | Anisette shared libraries for local Unicorn emulator | **Only** if user explicitly sets `IPASIDE_ANISETTE=local` | Standard HTTPS GET |

> **Practical safety tip:** Although credentials are only ever sent directly to Apple over pinned TLS, Apple monitors automated logins and third-party sideloading patterns — using a **spare Apple ID** protects your primary Apple account from temporary locks or wasted 7-day App ID quota.

---

## Features & Apple Free Account Limits

### What It Can Do
- **Sign and install any `.ipa`** with a free Apple ID over **USB or Wi-Fi** (configurable per session or automatic fallback).
- **Drag and drop** `.ipa`, `.deb`, and `.dylib` files directly into the window; reads icons, bundle IDs, versions, and extensions inline.
- **Inject tweaks** from rootful, rootless, or roothide `.deb` packages as well as raw `.dylib` libraries.
- **LiveContainer integration**: Install [LiveContainer](https://github.com/LiveContainer/LiveContainer) (and SideStore-bundled LiveContainer builds) in one click and place apps inside it to work around the 3-app slot limit.
- **Pairing file management**: Export, import, create, or deliver pairing records for **SideStore**, **AltStore**, **LiveContainer**, and **EscapeOS / StikDebug** (`iOS 26.4+` Remote Pairing keys over USB).
- **Dopamine jailbreak helper**: Checks device chip + iOS compatibility and sideloads the official Dopamine release.
- **Certificate, App ID, Device & Installed Apps management**: View remaining 7-day expiry countdowns, clean up certificates per machine/account, switch between multiple Apple IDs, or uninstall apps from your phone.

### Apple Free Account Constraints (Enforced by Apple)
- Signed apps **expire every 7 days** unless refreshed (`Library ▸ Refresh` or background auto-refresh).
- **Maximum 3 sideloaded apps** installed directly on a device at once across free Apple IDs (bypassable with **LiveContainer**).
- **~10 App ID registrations per 7 days** per Apple ID (multi-account switching is built in).
- **App Store encrypted `.ipa`s** cannot be re-signed without decryption; app extensions typically need stripping on free profiles.

---

## How It Works

```
┌───────────────────────────────┐    JSON over stdio     ┌───────────────────────────────┐
│   iPASide.Flutter (Dart)      │ ─────────────────────▶ │    iPASide.Engine (Python)    │
│   GTK3 / Win32 desktop UI     │ ◀───────────────────── │  pymobiledevice3 + GSA SRP-6a │
│   drag-drop, live progress    │    progress events     │   remote anisette + signer    │
└───────────────────────────────┘                        └───────────────────────────────┘
```

- **Device transport:** Pure-Python `pymobiledevice3` (`usbmuxd`, `lockdown`, `installation_proxy`, `afc`, Developer Mode, Wi-Fi `Network` discovery).
- **Signer:** Pure-Python Mach-O parser & CMS signer (`src/iPASide.Engine/ipaside_engine/signer/`) writing SHA-1 + SHA-256 CodeDirectories from the inside out across frameworks/extensions.
- **Background Refresh:** Runs `ipaside --auto-refresh` daily around midday via a `systemd --user` timer (`ipaside-autorefresh.timer`) on Linux or Task Scheduler on Windows.

---

## Build It Yourself

### Linux & AppImage

Prerequisites: **Flutter SDK (3.44+)**, **Clang**, **CMake**, **Ninja**, **GTK3 development headers** (`gtk3-devel` / `libgtk-3-dev`), **patchelf**, **`desktop-file-validate`**, **Python 3.12**, and **`uv`** (recommended for standalone CPython extraction during AppImage packaging).

```bash
# 1. Python engine dev environment & tests
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements-dev.txt
.venv/bin/python -m pytest

# 2. Flutter Linux desktop tests & analyzer
(cd src/iPASide.Flutter && flutter analyze --fatal-infos && flutter test)

# 3. Run UI directly from source (automatically picks up .venv Python engine)
(cd src/iPASide.Flutter && flutter run -d linux)

# 4. Build standalone x86_64 AppImage (dist/iPASide-<version>-x86_64.AppImage)
bash packaging/build-appimage.sh
```

Set `APPIMAGETOOL=/path/to/appimagetool-x86_64.AppImage` if `appimagetool` is not on `PATH`.

### Windows

Prerequisites: **Flutter SDK (3.44+)**, **Visual Studio 2022** ("Desktop development with C++"), **Python 3.12**, **Developer Mode enabled** (for plugin symlinks), and **Inno Setup** (for the installer).

```powershell
python -m venv .venv
.\.venv\Scripts\python -m pip install -r requirements-dev.txt
python -m pytest
(cd src\iPASide.Flutter; flutter analyze --fatal-infos; flutter test)
powershell -File packaging\build-installer.ps1 -Version 1.0.0
```

---

## Engine CLI

The Python engine can also be driven standalone with `--json` output:

| Command | Purpose |
|---|---|
| `doctor` | Check Python runtime, `pymobiledevice3`, `usbmuxd`/AMDS, Avahi/Bonjour, and devices |
| `devices` / `device-info` | List or inspect connected iOS devices |
| `login` | Apple ID sign-in (`--email`, `--code`, `--status`, `--accounts`, `--use`, `--logout`) |
| `inspect <ipa>` | Read `.ipa` metadata, entitlements, and icon |
| `sideload <ipa>` | Provision, sign, inject tweaks, and install |
| `livecontainer` | Install/manage LiveContainer and internal apps |
| `installs` / `refresh` / `forget` | Manage expiry registry and renew signatures |
| `signed` | Inspect or clean kept signed `.ipa` files (`--clean`) |
| `slots` / `revoke-cert` / `delete-app-id` | Inspect or manage Apple ID certificates and App IDs |
| `apps` / `uninstall` | List or remove apps on device |
| `pairing` | Export, import, create, or place pairing files (`--export`, `--import`, `--create`, `--deliver`) |

---

## Quality & Tests

Both suites run cleanly on Linux with lints treated as errors (`flutter analyze --fatal-infos`):

- **Engine (`pytest`)**: **764 passed**, 1 skipped (Windows-specific runtime skip) — Apple ID SRP auth, provisioning, signing, `.deb` extraction, Linux `usbmuxd`/Avahi/XDG paths, `pairing`, LiveContainer entitlements, expiry, and error mapping.
- **App (`flutter test`)**: **809 passed**, 23 skipped (Windows-only platform tests) — ViewModels, `EngineClient`/`EngineLocator`, Linux dialogs/`flock`/`systemd`/AppImage updater, accessibility semantics, and UI shell.
- **CI (`.github/workflows/ci.yml`)**: Runs Linux (`engine-linux`, `app-linux`, `build-linux` AppImage) and Windows (`engine`, `app`, `build` installer) pipelines.

---

## Legal & License

iPASide installs apps onto **your own device** using **your own Apple ID** — the same provisioning mechanism Xcode uses for personal development builds. Only install software you are entitled to run. iPASide is not affiliated with Apple Inc.; Apple, iPhone, iPad, and iOS are trademarks of Apple Inc.

Licensed under the [MIT License](LICENSE) © 2026 iPASide Contributors. Upstream project: [`pwnapplehat/iPASide`](https://github.com/pwnapplehat/iPASide).
