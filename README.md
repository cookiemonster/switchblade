[![Switchblade, a small, sharp launcher](site/og.png)](https://anoma.ly/switchblade/)

# Switchblade

A small, sharp launcher for macOS, Windows and Linux, written in [Blood](https://github.com/anomalyco/blood). Press a key to open apps, find files, search your clipboard and get quick answers.

[Try it in your browser](https://anoma.ly/switchblade/) · [Download the 18-second tour (MP4)](docs/tour.mp4?raw=true)

[![Switchblade demo: search for apps, open Actions, browse clipboard history, explore disk usage, check the weather and see upcoming events](docs/tour.webp)](https://anoma.ly/switchblade/)

<details>
<summary>Screenshots</summary>

<table>
  <tr>
    <td width="50%"><strong>Search</strong><br><img src="site/assets/search.webp" alt="Pinned apps and suggestions"></td>
    <td width="50%"><strong>Actions</strong><br><img src="site/assets/actions.webp" alt="Actions for Notes"></td>
  </tr>
  <tr>
    <td><strong>Clipboard</strong><br><img src="site/assets/clipboard.webp" alt="Clipboard history with a code preview"></td>
    <td><strong>Storage</strong><br><img src="site/assets/storage.webp" alt="Disk usage by folder"></td>
  </tr>
  <tr>
    <td><strong>Weather</strong><br><img src="site/assets/weather.webp" alt="San Francisco forecast"></td>
    <td><strong>Schedule</strong><br><img src="site/assets/schedule.webp" alt="Upcoming events and meeting links"></td>
  </tr>
</table>

</details>

## Download

| Platform | |
| --- | --- |
| **macOS 15+**, Apple Silicon | [Disk image](https://anoma.ly/release/switchblade/desktop/stable/macos-arm64-dmg) · [Zip](https://anoma.ly/release/switchblade/desktop/stable/macos-arm64) |
| **Windows 11 x64** (Windows 10 21H2 / build 19044+ best-effort) | [Installer](https://anoma.ly/release/switchblade/desktop/stable/windows-x64-setup) · [Zip](https://anoma.ly/release/switchblade/desktop/stable/windows-x64-zip) |
| **Linux x64**, Wayland or X11 | [AppImage](https://anoma.ly/release/switchblade/desktop/stable/linux-x64-appimage) · [DEB](https://anoma.ly/release/switchblade/desktop/stable/linux-x64-deb) · [RPM](https://anoma.ly/release/switchblade/desktop/stable/linux-x64-rpm) · [AUR](https://aur.archlinux.org/packages/switchblade-bin) · [Executable](https://anoma.ly/release/switchblade/desktop/stable/linux-x64) |

### NixOS

Added a Nix flake for Switchblade on x86_64 Linux. It builds from source and includes the desktop launcher and icons.
```sh
nix build .#switchblade
nix profile add .#switchblade 
```
Verified the sandboxed build, installation into a temporary Nix profile, and an offscreen render with Mesa. On non-NixOS systems, the package may need a Nix-compatible Vulkan driver, such as one provided by nixGL.

Or install with a package manager:

```sh
brew install --cask anomalyco/tap/switchblade   # macOS and Linux x64
yay -S switchblade-bin                          # Arch Linux (AUR)
```

The Mac app is signed and notarized, the Windows builds are Authenticode-signed, and both update themselves.

Linux needs glibc 2.38 or newer (`getconf GNU_LIBC_VERSION`). Make the AppImage or executable runnable with `chmod +x` and start `switchblade --background`. The built-in Summon Hotkey defaults to `Alt+Space` on X11 and on Wayland compositors whose `GlobalShortcuts` portal assigns keys (configurable in onboarding and Settings › Hotkeys). On Hyprland, the portal registers the shortcut without assigning a key, so add a bind in your Hyprland config for `switchblade --toggle` (or bind the `global` dispatcher to `switchblade:sb-1`); on compositors without the portal, bind a shortcut to `switchblade --toggle`.


## What’s inside

| Calculator and Weather | Storage |
| --- | --- |
| [![Calculate 18 × 24 and open the forecast](docs/demo/quick.webp)](docs/demo/switchblade.mp4) | [![Open Storage and explore the Library folder by size](docs/demo/storage.webp)](docs/demo/storage.mp4) |

Both previews use sample data. Select either preview for the MP4.

- **Search:** apps, files, settings and commands, ranked by what you use most.
- **Answers:** type `20% off 150`, `72 F to C` or `3pm pst in est` and press Return to copy the result.
- **Clipboard history:** find a clip by app or by day, or queue several and paste them together. It stays in files only your account can read, and skips password managers.
- **Windows:** snap windows into place and switch between them.
- **Storage and Uninstall** (macOS): see what fills your disk, and remove apps with the files they leave behind.
- **Everyday tools:** emoji, snippets, Quicklinks, translation, weather and timers.
- **Extensions:** add commands with a text file, or write sandboxed WebAssembly plugins in Blood.
- **Command line:** script the launcher with `switchblade <command>`, or connect an agent with `switchblade mcp`.

> [!WARNING]
> Uninstall normally moves apps to the Trash, but Homebrew removals are permanent. The optional Deep Clean runs Homebrew’s `--zap`, which can also delete data that isn’t on the list you reviewed.

## Build

```sh
git clone https://github.com/anomalyco/switchblade
cd switchblade
```

**macOS** on Apple Silicon, with the Xcode Command Line Tools:

```sh
./scripts/bootstrap.sh   # installs the pinned Blood compiler and a local signing certificate
./scripts/build.sh
./scripts/run.sh
```

**Linux x64**, with Clang, [wgpu-native](https://github.com/gfx-rs/wgpu-native) and the packages listed in the [release workflow](.github/workflows/release.yml):

```sh
./scripts/install-toolchain.sh linux-x86_64
./scripts/build-linux.sh   # builds .build/switchblade
```

With Nix flakes enabled on **Linux x64**, build or install from this checkout:

```sh
nix build .#switchblade
nix profile add .#switchblade
```

The flake builds Blood 0.0.30 and its standard library from
[Victor's Blood mirror](https://code.overheid.nl/victor/blood), using the
official GitHub release to bootstrap the compiler. Install it with
`nix profile add .#blood`. Switchblade itself uses Blood 0.0.28 from the
same mirror to match its locked dependencies.

The Nix package includes the desktop launcher entry and uses Nix for updates.
On NixOS, enable `hardware.graphics` to provide the Vulkan driver. On other
Linux distributions, use a Nix-compatible Vulkan driver, for example via nixGL.

To use your system's nixpkgs pin, add this repository as a source input
in the consuming flake. Substitute the absolute path to your Git checkout:

```nix
inputs.switchblade = {
  url = "git+file:///absolute/path/to/switchblade";
  flake = false;
};
```

In a NixOS module with `inputs` in scope, install the package with:

```nix
environment.systemPackages = [ (pkgs.callPackage inputs.switchblade { }) ];
```

For deployment, replace the local path with the `git+https://` URL of a
mirror containing `default.nix` and commit the updated `flake.lock`.
The build also fetches Blood, wgpu-native and Blood package dependencies.

**Windows 11 x64** (Windows 10 21H2 / build 19044+ best-effort), from Git Bash with LLVM, the MSVC Build Tools and the Windows SDK:

```sh
./scripts/install-toolchain.sh windows-x86_64
./scripts/build-windows.sh   # builds .build/win/switchblade.exe
```

To report a bug or suggest a feature, [open an issue](https://github.com/anomalyco/switchblade/issues). Pull requests are currently limited to collaborators.

## Docs

- [Deep links](docs/DEEP-LINKS.md)
- [Extensions](docs/EXTENSIONS.md)
- [WebAssembly plugins](docs/PLUGINS.md)
- [Moving from Raycast or Alfred](docs/MIGRATING-FROM-RAYCAST.md)
- [Syncing your settings](docs/SYNC.md)
- [Architecture](docs/ARCHITECTURE.md)

## License

[MIT](LICENSE)
