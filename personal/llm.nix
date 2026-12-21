{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:
let
  inherit (lib)
    mkIf
    mkAfter
    mkMerge
    mkEnableOption
    ;
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
  primary = config.system.primaryUser;
  agentsviewSetup = config.custom.agentsview.setup.enable;
in
{
  options.custom.agentsview.setup.enable =
    mkEnableOption "the agentsview skill and MCP entry for Claude Code";

  config = mkMerge [
    {
      # herdr's vendored libghostty-vt (Zig 0.15) finds the SDK through
      # xcode-select and xcrun, which fail in the sandbox, so shim both.
      # Remove once nixpkgs herdr adds apple-sdk on Darwin.
      nixpkgs.overlays = [
        # Module-level `lib` here causes infinite recursion; use `prev`.
        (
          final: prev:
          if !prev.stdenv.hostPlatform.isDarwin then
            { }
          else
            let
              sdkRoot = "${final.apple-sdk}/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk";
              xcodeShims = final.symlinkJoin {
                name = "xcode-shims";
                paths = [
                  (final.writeShellScriptBin "xcode-select" ''
                    echo "${final.apple-sdk}"
                  '')
                  (final.writeShellScriptBin "xcrun" ''
                    while [[ $# -gt 0 ]]; do
                      case "$1" in
                        --show-sdk-path) echo "${sdkRoot}"; exit 0 ;;
                      esac
                      shift
                    done
                    exit 1
                  '')
                ];
              };
            in
            {
              herdr = prev.herdr.overrideAttrs (old: {
                nativeBuildInputs = old.nativeBuildInputs ++ [
                  final.apple-sdk
                  final.darwin.cctools
                  xcodeShims
                ];
              });
            }
        )
      ];

      environment.systemPackages = with pkgs; [
        ollama # local models
        opencode # local agentic approach
        herdr # llm multiplexer
        graphify # codebase knowledge graph for agents
        (callPackage ../packages/claude-code/package.nix { })
      ];

      homebrew.casks = mkIf isDarwin [
        "antigravity-cli" # google-esque cursor alternative, so-so
        "claude" # useful for remote sessions
        "agentsview" # browse and search past agent sessions
        # Multiplayer agent threads, by zed. Skip its `delta` CLI symlink so it
        # does not shadow git-delta (the git pager) in /opt/homebrew/bin.
        # This only holds for the first install: brew does not store the flag,
        # so an upgrade relinks it. postActivation below removes it again.
        {
          name = "zed-delta";
          args.no_binaries = true;
        }
        "lm-studio" # me likey mlx without ollama, too
        "rcourtman/presspeech/presspeech" # one press dictation
      ];

      nix-homebrew = mkIf isDarwin {
        taps = {
          "rcourtman/homebrew-presspeech" = inputs.presspeech;
        };
        trust = {
          taps = [
            "rcourtman/presspeech"
          ];
        };
      };

      homebrew.brews = mkIf isDarwin [
        "rtk" # reduce token usage
        "kata" # local-first issue tracker for humans and agents
      ];

      # Drop zed-delta's CLI link if a cask upgrade put it back. Runs after brew.
      system.activationScripts.postActivation.text = mkIf isDarwin (mkAfter ''
        if [ "$(readlink /opt/homebrew/bin/delta)" = /Applications/Delta.app/Contents/MacOS/delta ]; then
          echo "removing zed-delta's delta link so git-delta wins..." >&2
          rm -f /opt/homebrew/bin/delta
        fi
      '');
    }

    (mkIf (isDarwin && agentsviewSetup) {
      # The CLI can hang until AgentsView.app has been opened once, so cap it
      # and never fail activation.
      system.activationScripts.agentsview.text = ''
        if [ -x /opt/homebrew/bin/agentsview ]; then
          echo "setting up agentsview for Claude Code..." >&2
          sudo --user=${primary} --set-home -- \
            env PATH="/opt/homebrew/bin:/usr/bin:/bin" \
            ${pkgs.coreutils}/bin/timeout 60 \
            /opt/homebrew/bin/agentsview agent setup --agent claude \
            || echo "warning: agentsview agent setup failed; open AgentsView.app once, then run it by hand" >&2
        fi
      '';
      # nix-darwin only runs known script names; postActivation runs after brew.
      system.activationScripts.postActivation.text = mkAfter config.system.activationScripts.agentsview.text;
    })
  ];
}
