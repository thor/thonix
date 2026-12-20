{ pkgs, ... }:
let
  fonts = with pkgs; [
    fantasque-sans-mono
    nerd-fonts.fantasque-sans-mono
  ];
in
{
  # Setup my fants
  fonts.packages = fonts;

  imports = [
    ./darwin.nix
    ./yabai.nix
    # yabai can't focus spaces on macOS 27 yet, so this does it instead.
    # TODO: drop once yabai's scripting addition supports macOS 27.
    ./instant-space-switcher.nix
  ];

}
