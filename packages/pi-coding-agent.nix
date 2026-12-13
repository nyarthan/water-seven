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
    version = "1.10.0";

    src = fetchFromGitHub {
      owner = "earendil-works";
      repo = "pi";
      tag = "v${finalAttrs.version}";
      hash = "sha256-ip/MzyjVi29f2MoYCYYPIN3UpeUmAElD2U7D/h5A6KE=";
    };

    npmDepsHash = "sha256-Y9cQ9Ow4hC/nY7fxpDziEPU3BNVZXsWXYHvYQGI7X30=";
    npmDeps = fetchNpmDeps {
      inherit (finalAttrs) src;
      name = "pi-coding-agent-${finalAttrs.version}-npm-deps";
      hash = finalAttrs.npmDepsHash;
    };

    modelData = fetchurl {
      url = "https://registry.npmjs.org/@earendil-works/pi-ai/-/pi-ai-${finalAttrs.version}.tgz";
      hash = "sha256-9CBEAIPUAZ6VfrqoytZ9gYc8ZmIy8Ii5vE3UrlWNfBE=";
    };
  }
)
