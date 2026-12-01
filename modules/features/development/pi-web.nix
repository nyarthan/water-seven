{
  modules.homeManager.pi-web =
    { lib, pkgs, ... }:
    let
      browse = pkgs.callPackage ../../../packages/browse.nix { };
    in
    {
      home.packages = [ browse ];
      waterSeven.pi.mcpServers = {
        browse = {
          command = lib.getExe browse;
          args = [ "mcp" ];
          description = "Use real browser tabs and existing logins through Browse; navigate, read, interact, and take screenshots";
          exposure = "codemode";
        };
        tinyfish = {
          url = "https://agent.tinyfish.ai/mcp";
          description = "Search the web and fetch clean page content through TinyFish";
          exposure = "codemode";
          # Only the requested read tools, including when upstream adds more tools.
          toolExposure = {
            "*" = "hidden";
            search = "codemode";
            fetch_content = "codemode";
          };
        };
      };
    };

  perSystem = { pkgs, ... }: {
    packages.browse = pkgs.callPackage ../../../packages/browse.nix { };
  };
}
