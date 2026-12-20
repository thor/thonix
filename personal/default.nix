{ pkgs, lib, ... }:
let
  inherit (lib) mkIf;
  inherit (pkgs.stdenv.hostPlatform) isDarwin;

  # nixpkgs has an old hash for the josm 19700 macOS zip.
  # NixOS/nixpkgs#592346 took the hash from one JOSM build.
  # JOSM then ran the build again (JOSM/josm run 44933097964).
  # That build signed the app again and replaced the zip under the same name.
  # This override uses the new hash, on darwin only.
  # If nixpkgs changes the josm version, eval shows a warning. Then remove this override.
  josm =
    if !isDarwin then
      pkgs.josm
    else if pkgs.josm.version != "19700" then
      lib.warn "personal/default.nix: josm is now ${pkgs.josm.version}; remove the 19700 hash override" pkgs.josm
    else
      pkgs.josm.overrideAttrs (_: {
        installPhase = ''
          mkdir -p $out/Applications
          ${pkgs.unzip}/bin/unzip ${
            pkgs.fetchurl {
              url = "https://josm.openstreetmap.de/download/macosx/josm-macos-19700-java25.zip";
              hash = "sha256-KRbT4DXiv3ocT4h+2urADviElXizAkmhe11SdZt0uI0=";
            }
          } 'JOSM.app/*' -d $out/Applications
        '';
      });

  corePackages = with pkgs; [
    # core utilities
    bat # bats are better than cats
    delta # pretty good looking diffs
    pay-respects # fuck with suggestions
    eza # ls replacement
    fzf # selector from heaven
    fd # file finder
    parallel # run in parallel
    ripgrep # fast searcher
    # neovim and friends
    neovim # the best vim
    luarocks # deps for neovim lua packages
    vscode # visual goto
    # multiplex and similarly
    # note: see ./llm.nix for herdr et al.
    tmux # screen replacement
    # web and stuff
    httpie
    mtr
    # dotfile manager I could get rid of in the long run
    rcm
    # all about the theming
    tinty
    sheldon # source and fetch zsh plugins
    starship # it's neat
    # archives
    keka
    # nix
    nix-search-cli # better search
    nixd # beautiful linking
    nixfmt # formatting for nixd
    nix-index # local database
    # fun
    josm
  ];

  development = with pkgs; [
    # not really development, but ansible will do, too
    # Disabled due to NixOS/nixpkgs#400373
    # ansible
    # NOTE: this isn't the nix way, but I'm not handling nvim with nix quite yet
    cmake
    protobuf # protobuf
    watch # not the best, but need it
    # environments and stuff
    direnv
    # whether nix or not, use mise for projects where non-nixers exist
    mise
    # js
    nodejs
    pnpm
    # python
    python3 # don't pretend python 2 is getting anywhere near close
    uv
    # go
    go
    # git and stuff
    git # source control
    jujutsu # source control, but different
    gnupg # signature verifications
    watchman # jujutsu: helpful file monitor
    jjui # delicious
    gh # github
    lazygit # tui for git
    # network and fun
    cloudflared
  ];

  docs = [
    tex
  ];

  services = with pkgs; [
    rbw # bitwarden cli client
    bitwarden-cli # another cli client
    pinentry-tty # runtime dependency of rbw
    maestral # files, I need them
    # steam # some entertainment necessary
  ];

  # Add a custom tex package
  tex = (
    pkgs.texliveSmall.withPackages (
      ps: with ps; [
        texdoc # recommended package to navigate the documentation
        cm-super
        cm-super.texdoc # documentation of cm-super
        dvisvgm
        dvipng # for preview and export as html
        wrapfig
        amsmath
        ulem
        hyperref
        capt-of
        #(setq org-latex-compiler "lualatex")
        #(setq org-preview-latex-default-process 'dvisvgm)
      ]
    )
  );
in
{
  # List packages installed in system profile. To search by name, run:
  # $ nix-env -qaP | grep wget
  environment.systemPackages = corePackages ++ development ++ services ++ docs;

  # desktop-notifier 6.3.0 needs rubicon-objc 0.5.7 or later.
  # nixpkgs has rubicon-objc 0.5.3, so the maestral build fails.
  # This overlay changes rubicon-objc to 0.5.7 for these two versions only.
  # If nixpkgs changes one of the versions, eval shows a warning. Then remove this overlay.
  nixpkgs.overlays = [
    # Module-level `lib` here causes infinite recursion; use `prev`.
    (final: prev: {
      pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
        # Keep the condition inside the value. An `if` around the attribute set
        # causes infinite recursion, because Nix must know the attribute names first.
        (pyfinal: pyprev: {
          rubicon-objc =
            if pyprev.rubicon-objc.version == "0.5.3" && pyprev.desktop-notifier.version == "6.3.0" then
              pyprev.rubicon-objc.overridePythonAttrs (old: rec {
                version = "0.5.7";
                src = prev.fetchFromGitHub {
                  owner = "beeware";
                  repo = "rubicon-objc";
                  tag = "v${version}";
                  hash = "sha256-dsEx9cPkJAgShDne4YbY2yaHQsSS8ljXhX2TpOzfNS4=";
                };
                # 0.5.7 moved the tests to testbed/, and the nixpkgs check phase cannot build them.
                # The import check still runs.
                doCheck = false;
              })
            else
              prev.lib.warn "personal/default.nix: rubicon-objc is ${pyprev.rubicon-objc.version} and desktop-notifier is ${pyprev.desktop-notifier.version}; remove the rubicon-objc 0.5.7 overlay" pyprev.rubicon-objc;
        })
      ];
    })
  ];

  # Enable beautiful direnv
  programs.direnv.enable = true;

  homebrew.brews = mkIf isDarwin [
    "ansible" # temporarily while broken see NixOS/nixpkgs#400373
    "winetricks" # wine baby
    "mas" # search and install apps from the macOS App Store
    "tree-sitter-cli" # ties into nvim
  ];

  homebrew.casks = mkIf isDarwin [
    "discord" # ooof not actually irc
    "iterm2" # terminal emulator
    "ghostty" # terminal emulator with speed
    "cmux" # native tmux based on libghostty
    "google-chrome" # browser most of the time
    "todoist-app" # tasks
    "anki" # how to learn
    "wifiman" # handy to get home
    "nordvpn" # it is what it is
    "parallels" # virtual machines
    "steam" # some entertainment, yeah?
    "calibre" # books god damn
    "obsidian" # notes to replace dendron
    "signal" # chats
    "rescuetime" # tracking my own time usage (and productivity)
    "antinote" # delightful little temporary note app
    "qlmarkdown" # markdown previews
    "parsec" # the power of accelerated remote desktop
    "yojam" # rule-based browser selection
    "vlc" # plays anything
    "zed" # fast editor
  ];

  homebrew.masApps = mkIf isDarwin {
    "Bitwarden" = 1352778147;
    # networking
    "Wireguard" = 1451685025;
    # productivity and stuff
    "reMarkable desktop" = 1276493162;
    # time tracking is useful
    "Toggl Track" = 1291898086;
    # basic macOS apps
    "Pages" = 361309726;
    "Numbers" = 361304891;
    "Keynote" = 361285480;
  };

  imports = [
    ./brew.nix
    ./development.nix
    ./llm.nix
    ./system.nix
    ./ux
    ./rust.nix
    ./wine.nix
  ];
}
