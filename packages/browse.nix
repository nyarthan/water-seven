{
  autoPatchelfHook,
  fetchurl,
  lib,
  makeWrapper,
  stdenv,
  stdenvNoCC,
}:
let
  version = "0.1.5";
  platform =
    {
      aarch64-darwin = {
        name = "darwin-arm64";
        hash = "sha512-c3jdW5KyvTkfLPThVxowNaHydLd8asiUvb85sSvfSrLRaBpECFrpNO+OICUZnebsHc/hDX9rXZ2DahkYN5+dKA==";
      };
      aarch64-linux = {
        name = "linux-arm64";
        hash = "sha512-EEOo0Sk4jDtifLW40CHjMiGlRgOW/SSNXtqUnomppXUqIVGDmlXRzPkQrm/26t0lwZOUdSkxro0yAML80Tw9nA==";
      };
      x86_64-linux = {
        name = "linux-x64";
        hash = "sha512-4C5eUD1WkeozFRTsnSWRCzeMHbVs3FOp2QEI5+/yqJSFy00Sc+E7YvC01lSnEEmdWy85AMUCsrqqwNAFJTGa1A==";
      };
    }
    .${stdenvNoCC.hostPlatform.system}
      or (throw "Browse does not support ${stdenvNoCC.hostPlatform.system}");
in
stdenvNoCC.mkDerivation {
  pname = "browse";
  inherit version;

  # Upstream's native executable; no npm launcher, installer, or mutable global package.
  src = fetchurl {
    url = "https://registry.npmjs.org/@opencode/browse-${platform.name}/-/browse-${platform.name}-${version}.tgz";
    inherit (platform) hash;
  };
  sourceRoot = "package";

  nativeBuildInputs = [
    makeWrapper
  ]
  ++ lib.optionals stdenvNoCC.hostPlatform.isLinux [ autoPatchelfHook ];
  buildInputs = lib.optionals stdenvNoCC.hostPlatform.isLinux [ stdenv.cc.cc.lib ];
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 bin/browse "$out/libexec/browse"
    install -Dm644 LICENSE "$out/share/licenses/browse/LICENSE"
    makeWrapper "$out/libexec/browse" "$out/bin/browse" \
      --set OPENCODE_BROWSER_AUTO_UPDATE off \
      --set OPENCODE_BROWSER_TOOLS plain
    runHook postInstall
  '';

  meta = {
    description = "Let agents use your real browser through a local MCP relay";
    homepage = "https://github.com/anomalyco/browse";
    license = lib.licenses.mit;
    mainProgram = "browse";
    platforms = [
      "aarch64-darwin"
      "aarch64-linux"
      "x86_64-linux"
    ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
