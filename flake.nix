{
  description = "Switchblade, a native launcher for apps, files, and clipboard history";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      packages.${system} = rec {
        switchblade = pkgs.callPackage ./packaging/nix/package.nix { };
        default = switchblade;
      };
    };
}
