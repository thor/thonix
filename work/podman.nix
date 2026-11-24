{
  pkgs,
  lib,
  ...
}:
let
  inherit (lib) mkIf;
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
in
mkIf isDarwin {
  homebrew.brews = [
    "podman"
    "podman-compose"
  ];

  homebrew.casks = [
    "podman-desktop"
  ];
}
