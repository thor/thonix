{
  lib,
  stdenvNoCC,
  fetchurl,
  makeBinaryWrapper,
}:
let
  sources = lib.importJSON ./sources.json;
  inherit (stdenvNoCC.hostPlatform) node;
  platform = "${node.platform}-${node.arch}";
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "claude-code";
  inherit (sources) version;

  src = fetchurl {
    url = "https://downloads.claude.ai/claude-code-releases/${finalAttrs.version}/${platform}/claude";
    sha256 = sources.hashes.${platform};
  };

  dontUnpack = true;
  dontStrip = true;

  nativeBuildInputs = [ makeBinaryWrapper ];

  installPhase = ''
    runHook preInstall
    install -Dm755 $src $out/bin/claude
    wrapProgram $out/bin/claude \
      --set DISABLE_AUTOUPDATER 1 \
      --set DISABLE_INSTALLATION_CHECKS 1
    runHook postInstall
  '';

  meta = {
    description = "Agentic coding tool for the terminal";
    homepage = "https://claude.com/product/claude-code";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [
      "aarch64-darwin"
      "x86_64-darwin"
    ];
    mainProgram = "claude";
  };
})
