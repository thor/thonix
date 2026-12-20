{ pkgs, lib, ... }:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;

  # v3.1 is the first release that switches spaces on macOS 27. Drop this
  # override once nixpkgs passes 2.0.
  instant-space-switcher = pkgs.instant-space-switcher.overrideAttrs (
    finalAttrs: _: {
      version = "3.1";
      src = pkgs.fetchurl {
        url = "https://github.com/jurplel/InstantSpaceSwitcher/releases/download/v${finalAttrs.version}/InstantSpaceSwitcher-${finalAttrs.version}.dmg";
        hash = "sha256-rsy241SZcA1Ot/cdfRKwrFnRtCfLMV8nW6HfA9nJ5eo=";
      };
    }
  );
in
lib.mkIf isDarwin {
  environment.systemPackages = [ instant-space-switcher ];

  launchd.user.agents.instant-space-switcher = {
    command = "/Applications/Nix Apps/InstantSpaceSwitcher.app/Contents/MacOS/InstantSpaceSwitcher";
    serviceConfig.RunAtLoad = true;
  };

  # NOTE: the release is ad-hoc signed, so macOS forgets the Accessibility
  # grant on each version bump and it needs re-approving in System Settings.
}
