{
  fetchurl,
  installShellFiles,
  lib,
  stdenvNoCC,
  writableTmpDirAsHomeHook,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "mise";
  version = "2026.12.10";

  src = fetchurl {
    url = "https://github.com/jdx/mise/releases/download/v${finalAttrs.version}/mise-v${finalAttrs.version}-macos-arm64.tar.gz";
    hash = "sha256-RdXkN2SiOCp+jrMjQdOLXR/XJp6zII3tlZ/fAqbAbFA=";
  };

  nativeBuildInputs = [
    installShellFiles
    writableTmpDirAsHomeHook
  ];
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    install -Dm755 bin/mise "$out/bin/mise"
    install -Dm644 bin/mise.d "$out/bin/mise.d"
    install -Dm644 LICENSE "$out/share/licenses/mise/LICENSE"
    installManPage man/man1/mise.1
    installShellCompletion --cmd mise \
      --bash <("$out/bin/mise" completion bash) \
      --fish <("$out/bin/mise" completion fish) \
      --zsh <("$out/bin/mise" completion zsh)

    mkdir -p "$out/lib/mise"
    touch "$out/lib/mise/.disable-self-update"

    runHook postInstall
  '';

  meta = {
    description = "Front-end to your dev env";
    homepage = "https://mise.jdx.dev/";
    license = lib.licenses.mit;
    mainProgram = "mise";
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
