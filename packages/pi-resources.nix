{
  lib,
  stdenvNoCC,
  fetchPnpmDeps,
  pnpmConfigHook,
  pnpm_11,
  nodejs_24,
  oxfmt,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "water-seven-pi-resources";
  version = "1";

  src = lib.fileset.toSource {
    root = ../native/pi;
    fileset = lib.fileset.unions [
      ../native/pi/agents
      ../native/pi/extensions
      ../native/pi/package.json
      ../native/pi/patches
      ../native/pi/pnpm-lock.yaml
      ../native/pi/pnpm-workspace.yaml
      ../native/pi/settings.json
      ../native/pi/themes
      ../native/pi/tsconfig.json
    ];
  };

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) pname version src;
    pnpm = pnpm_11;
    fetcherVersion = 3;
    hash = "sha256-s47KRUkEGJ6SfMQptUJjYI/E8HpY+gzSYkgL3ba8Lbw=";
  };

  nativeBuildInputs = [
    nodejs_24
    oxfmt
    pnpmConfigHook
    pnpm_11
  ];

  buildPhase = ''
    runHook preBuild
    pnpm types
    node --test extensions/ask-user-question*.test.mjs extensions/rex-context.test.mjs extensions/subagents-codemode.test.mjs
    pnpm prune --prod --ignore-scripts
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p "$out"
    cp -R agents extensions themes node_modules package.json "$out/"
    runHook postInstall
  '';
})
