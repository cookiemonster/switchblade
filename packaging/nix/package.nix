{
  lib,
  bloodSrc ? null,
  callPackage,
  llvmPackages_22,
  fetchurl,
  runCommand,
  cacert,
  desktop-file-utils,
  gitMinimal,
  makeWrapper,
  patchelf,
  pkg-config,
  unzip,
  wayland-scanner,
  cairo,
  fontconfig,
  freetype,
  harfbuzz,
  libgcc,
  libpng,
  libxcb,
  libxkbcommon,
  wayland,
  wayland-protocols,
  curl,
  glib,
  libnotify,
  vulkan-loader,
  wl-clipboard,
  wtype,
  xclip,
  xdg-utils,
  xdotool,
}:
let
  inherit (llvmPackages_22) stdenv;
  root = ../..;
  src = lib.cleanSourceWith {
    src = lib.cleanSource root;
    filter =
      path: _:
      !(builtins.elem (baseNameOf path) [
        ".blood"
        ".build"
        ".toolchain"
        "result"
        "std"
      ]);
  };
  toolchainLines = lib.splitString "\n" (builtins.readFile (root + "/scripts/toolchain.sh"));
  toolchainPin =
    name:
    let
      prefix = ''${name}="'';
      line =
        lib.findFirst (lib.hasPrefix prefix) (throw "Missing ${name} in scripts/toolchain.sh")
          toolchainLines;
    in
    lib.removeSuffix "\"" (lib.removePrefix prefix line);
  bloodVersion = toolchainPin "BLOOD_TAG";
  bloodToolchain = callPackage ./blood.nix {
    src = bloodSrc;
    version = bloodVersion;
    seedHash = toolchainPin "BLOOD_LINUX_TAR_SHA256";
  };
  bloodRelease = fetchurl {
    url = "https://github.com/anomalyco/blood/releases/download/v${bloodVersion}/blood-${bloodVersion}-linux-x86_64.tar.gz";
    sha256 = toolchainPin "BLOOD_LINUX_TAR_SHA256";
  };
  blood = if bloodSrc != null then "${bloodToolchain}/bin" else bootstrapBlood;
  bootstrapBlood = runCommand "blood-toolchain-${bloodVersion}" { nativeBuildInputs = [ patchelf ]; } ''
    mkdir -p "$out"
    tar -xzf ${bloodRelease} -C "$out" blood std-store LICENSE UNICODE-LICENSE.txt
    patchelf --set-interpreter ${stdenv.cc.bintools.dynamicLinker} \
      --set-rpath "${lib.makeLibraryPath [ stdenv.cc.libc ]}" "$out/blood"
  '';
  lockId = builtins.substring 0 12 (builtins.hashFile "sha256" (root + "/package.lock"));
  # Blood verifies package.lock and downloads its native FFI archives here,
  # so the actual Switchblade build can run offline inside the sandbox.
  bloodDeps =
    runCommand "switchblade-blood-deps-${bloodVersion}-${lockId}"
      {
        nativeBuildInputs = [
          curl
          gitMinimal
        ];
        outputHashAlgo = "sha256";
        outputHashMode = "recursive";
        outputHash = "sha256-F0sAVD+g5TADsZsURe+Ega/2a78BQ3SeVJ3BU8c9Fd8=";
      }
      ''
        export HOME="$TMPDIR"
        export SSL_CERT_FILE="${cacert}/etc/ssl/certs/ca-bundle.crt"
        export GIT_SSL_CAINFO="$SSL_CERT_FILE"
        export BLOOD_PKG_CACHE="$out"
        mkdir -p "$out"
        cd ${src}
        ${blood}/blood pkg fetch
        # Keep the verified package trees and receipts, without the Git transport cache.
        rm -r "$out/git"
      '';
  # Match the static wgpu-native SDK used by the Linux release workflow.
  wgpu = fetchurl {
    url = "https://github.com/gfx-rs/wgpu-native/releases/download/v29.0.1.1/wgpu-linux-x86_64-release.zip";
    sha256 = "95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a";
  };
  linkLibraries = [
    cairo
    fontconfig
    freetype
    harfbuzz
    libgcc
    libpng
    libxcb
    libxkbcommon
    wayland
  ];
  libraryPath = lib.makeLibraryPath linkLibraries;
  runtimeTools = [
    curl
    glib
    libnotify
    wl-clipboard
    wtype
    xclip
    xdg-utils
    xdotool
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "switchblade";
  version = lib.removeSuffix "\n" (builtins.readFile (root + "/VERSION"));

  inherit src;

  strictDeps = true;
  nativeBuildInputs = [
    desktop-file-utils
    llvmPackages_22.lld
    makeWrapper
    patchelf
    pkg-config
    unzip
    wayland-scanner
  ];
  buildInputs = linkLibraries ++ [ wayland-protocols ];

  postPatch = ''
    patchShebangs --build scripts/build-linux.sh scripts/style-lint.sh scripts/write-build-info.sh
  '';

  buildPhase = ''
    runHook preBuild

    export HOME="$TMPDIR"
    export SWITCHBLADE_BLOOD="${blood}/blood"
    export BLOOD_OFFLINE=1
    export BLOOD_PKG_CACHE="$TMPDIR/blood-packages"
    cp -R ${bloodDeps} "$BLOOD_PKG_CACHE"
    chmod -R u+w "$BLOOD_PKG_CACHE"

    # Keep real system headers under the compiler prefix for Blood's FFI
    # header checks. Nix's glibc headers link into a separate kernel headers output.
    ccRoot="$TMPDIR/blood-clang"
    clangResources="$("$CC" -print-resource-dir)"
    mkdir -p "$ccRoot/lib/clang"
    cp -RL "$clangResources/include" "$ccRoot/lib/clang/include"
    cp -RL ${lib.getDev stdenv.cc.libc}/include "$ccRoot/include"
    makeWrapper "$(command -v "$CC")" "$ccRoot/bin/clang" \
      --add-flags "-nobuiltininc -isystem $ccRoot/lib/clang/include -isystem $ccRoot/include"
    export BLOOD_CC="$ccRoot/bin/clang"

    export WGPU_NATIVE_PREFIX="$TMPDIR/wgpu-native"
    unzip -q ${wgpu} 'include/webgpu/*' 'lib/libwgpu_native.a' -d "$WGPU_NATIVE_PREFIX"
    # build-linux.sh runs the freshly linked executable before Nix fixup.
    LD_LIBRARY_PATH="${libraryPath}" SWITCHBLADE_VERSION=${lib.escapeShellArg finalAttrs.version} \
      SWITCHBLADE_BUILD_CHANNEL=local ./scripts/build-linux.sh

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    install -Dm755 .build/switchblade "$out/bin/switchblade"
    install -Dm644 packaging/aur/switchblade.desktop "$out/share/applications/switchblade.desktop"
    install -Dm644 assets/icons/vamp.png "$out/share/icons/hicolor/512x512/apps/switchblade.png"
    install -Dm644 assets/AppIcon-1024.png "$out/share/icons/hicolor/512x512@2/apps/switchblade.png"
    install -Dm644 assets/AppIcon-1024.png "$out/share/icons/hicolor/1024x1024/apps/switchblade.png"
    install -Dm644 LICENSE "$out/share/licenses/switchblade/LICENSE"
    install -Dm644 libs/bwasm/LICENSE "$out/share/licenses/switchblade/LICENSE.bwasm"

    patchelf --add-rpath "${libraryPath}" "$out/bin/switchblade"

    # wgpu loads the Vulkan loader dynamically rather than linking it.
    wrapProgram "$out/bin/switchblade" \
      --suffix LD_LIBRARY_PATH : "${lib.makeLibraryPath [ vulkan-loader ]}" \
      --suffix PATH : "${lib.makeBinPath runtimeTools}"

    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck

    version="$("$out/bin/switchblade" --version)"
    test "$version" = ${lib.escapeShellArg "switchblade ${finalAttrs.version} (local)"}
    "$out/bin/switchblade" --help >/dev/null
    desktop-file-validate "$out/share/applications/switchblade.desktop"

    runHook postInstallCheck
  '';

  meta = {
    description = "Native keyboard launcher for apps, files, and clipboard history";
    homepage = "https://anoma.ly/switchblade/";
    license = lib.licenses.mit;
    mainProgram = "switchblade";
    platforms = [ "x86_64-linux" ];
  };
})
