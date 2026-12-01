{
  pi-coding-agent,
  fetchFromGitHub,
  fetchurl,
  fetchNpmDeps,
}:
# Keep Pi current without moving the shared unstable package universe.
# Drop this override once the shared pin provides this release or newer.
pi-coding-agent.overrideAttrs (
  finalAttrs: _previousAttrs: {
    version = "1.7.0";

    src = fetchFromGitHub {
      owner = "earendil-works";
      repo = "pi";
      tag = "v${finalAttrs.version}";
      hash = "sha256-EevNAo5UMNFm9PqKnBpShkbzw+qUtSgdmd5K+bY/EGc=";
    };

    npmDepsHash = "sha256-ca1P7AdtYPeJ77N9qjLXCav5ZwcNxrANm+qrybmdtiI=";
    npmDeps = fetchNpmDeps {
      inherit (finalAttrs) src;
      name = "pi-coding-agent-${finalAttrs.version}-npm-deps";
      hash = finalAttrs.npmDepsHash;
    };

    modelData = fetchurl {
      url = "https://registry.npmjs.org/@earendil-works/pi-ai/-/pi-ai-${finalAttrs.version}.tgz";
      hash = "sha256-0N1Ubnx8Hf2rZYK+ihd+0RhMyFe2qHbT71dqHMgIihI=";
    };
  }
)
