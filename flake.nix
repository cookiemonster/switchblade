{
  description = "Switchblade, a native launcher for apps, files, and clipboard history";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
  inputs.blood = {
    url = "git+https://code.overheid.nl/victor/blood?ref=refs/tags/v0.0.30&shallow=1";
    flake = false;
  };
  # Switchblade's package.lock requires the matching Blood release.
  inputs.switchbladeBlood = {
    url = "git+https://code.overheid.nl/victor/blood?ref=refs/tags/v0.0.28&shallow=1";
    flake = false;
  };

  outputs =
    inputs@{ nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      packages.${system} = rec {
        blood = pkgs.callPackage ./packaging/nix/blood.nix {
          src = inputs.blood;
          version = "0.0.30";
          seedHash = "634709a5df3dcea0b6922ad6d48c426cfe92987f1457c4a13e678ab4915cf1ab";
        };
        switchblade = pkgs.callPackage ./. { bloodSrc = inputs.switchbladeBlood; };
        default = switchblade;
      };
    };
}
