{
  src,
  version,
  seedHash,
  fetchurl,
  llvmPackages_22,
  patchelf,
  lib,
}:
let
  inherit (llvmPackages_22) stdenv;
  # Blood is self-hosting. Only the bootstrap compiler comes from the binary release.
  seed = fetchurl {
    url = "https://github.com/anomalyco/blood/releases/download/v${version}/blood-${version}-linux-x86_64.tar.gz";
    sha256 = seedHash;
  };
in
stdenv.mkDerivation {
  pname = "blood";
  inherit src version;
  nativeBuildInputs = [ patchelf llvmPackages_22.lld ];
  dontConfigure = true;
  # The standard library seal binds the final compiler bytes.
  dontFixup = true;
  buildPhase = ''
    export HOME="$TMPDIR" BLOOD_CC="$CC" BLOOD_JOBS=2 BLOOD_OFFLINE=1
    mkdir "$TMPDIR/seed"
    tar -xzf ${seed} -C "$TMPDIR/seed" blood std-store
    patchelf --set-interpreter ${stdenv.cc.bintools.dynamicLinker} \
      --set-rpath "${lib.makeLibraryPath [ stdenv.cc.libc ]}" "$TMPDIR/seed/blood"
    sh tools/stage-bootstrap-ws.sh "$TMPDIR/compiler-src" "$PWD"
    cd "$TMPDIR/compiler-src"
    "$TMPDIR/seed/blood" --db "$TMPDIR/db" build blood.drive.main -o "$TMPDIR/blood"
  '';
  installPhase = ''
    install -Dm755 "$TMPDIR/blood" "$out/bin/blood"
    "$out/bin/blood" --version | grep -F "blood $version "
    "$out/bin/blood" build --std-store "$out/bin/std-store"
    install -Dm644 ${src}/LICENSE "$out/share/licenses/blood/LICENSE"
  '';
  meta.mainProgram = "blood";
}
