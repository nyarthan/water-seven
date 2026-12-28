{
  autoPatchelfHook,
  fetchFromGitHub,
  fetchurl,
  lib,
  makeWrapper,
  stdenv,
  stdenvNoCC,
  tree-sitter,
  vimUtils,
}:
let
  version = "0.0.25";
  releases = {
    aarch64-darwin = {
      name = "macos-arm64";
      hash = "sha256-1IDxPIBaEagpKX/V3MnLDO9x+8u6yuh3Jd0+2qvb5WY=";
    };
    aarch64-linux = {
      name = "linux-arm64";
      hash = "sha256-aKDdCfQ4buijnEEghX4BX8lK+hgwypg0G7eg+ylLIkk=";
    };
    x86_64-linux = {
      name = "linux-x86_64";
      hash = "sha256-DF6Qh37aKhdFANvgLzezWwxedxp+YJGbPrQstRf9foQ=";
    };
  };
  release = releases.${stdenvNoCC.hostPlatform.system};

  # Use the generated parser pinned by editors/zed/extension.toml in this release.
  grammar = tree-sitter.buildGrammar {
    language = "blood";
    version = "0.1.0";
    src = fetchFromGitHub {
      owner = "anomalyco";
      repo = "tree-sitter-blood";
      rev = "53868306130cb4039580b2d12bf9d57684f93ab8";
      hash = "sha256-5QUow1++wPsIuoDDuCIO/WQfLENPzgGqlgAFRE8BxIc=";
    };
  };
in
{
  plugin = vimUtils.buildVimPlugin {
    pname = "blood.nvim";
    inherit version;
    src = fetchFromGitHub {
      owner = "anomalyco";
      repo = "blood";
      tag = "v${version}";
      hash = "sha256-2u4qny62ikTgKrgdQzO0ZXVj7nXwHL4GJCtEB6c1bFE=";
    };
    sourceRoot = "source/editors/nvim";
    # Only use the Neovim queries, not the grammar's Zed queries.
    postInstall = ''
      mkdir -p "$out/parser"
      ln -s ${grammar}/parser "$out/parser/blood.so"
    '';
  };

  lsp = stdenvNoCC.mkDerivation {
    pname = "blood-lsp";
    inherit version;
    src = fetchurl {
      url = "https://github.com/anomalyco/blood/releases/download/v${version}/blood-${version}-${release.name}.tar.gz";
      inherit (release) hash;
    };
    sourceRoot = ".";
    nativeBuildInputs = [
      makeWrapper
    ]
    ++ lib.optionals stdenvNoCC.hostPlatform.isLinux [ autoPatchelfHook ];
    buildInputs = lib.optionals stdenvNoCC.hostPlatform.isLinux [ stdenv.cc.cc.lib ];
    dontBuild = true;
    dontStrip = true;

    # Keep the standard library next to the executable and leave the project's
    # own blood command (including mise shims) alone.
    installPhase = ''
      runHook preInstall
      install -Dm755 blood "$out/libexec/blood"
      cp -R std-store "$out/libexec/"
      makeWrapper "$out/libexec/blood" "$out/bin/blood-lsp" --add-flags lsp
      install -Dm644 LICENSE "$out/share/licenses/blood/LICENSE"
      runHook postInstall
    '';

    meta = {
      description = "Blood language server";
      homepage = "https://github.com/anomalyco/blood";
      license = lib.licenses.mit;
      platforms = builtins.attrNames releases;
      sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    };
  };
}
