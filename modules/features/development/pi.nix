{ inputs, ... }:
let
  githubMcp = {
    url = "https://api.githubcopilot.com/mcp/";
    headers.Authorization = "!printf 'Bearer '; gh auth token";
    description = "Search and manage GitHub repositories, issues, pull requests, and actions";
    exposure = "codemode";
  };
in
{
  modules.homeManager = {
    pi =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        unstable = import inputs.nixpkgs-unstable {
          inherit (pkgs.stdenv.hostPlatform) system;
        };
        pi = unstable.callPackage ../../../packages/pi-coding-agent.nix { };
        piResources = pkgs.callPackage ../../../packages/pi-resources.nix { };
        jsonFormat = pkgs.formats.json { };
        settings = jsonFormat.generate "pi-settings.json" (
          builtins.fromJSON (builtins.readFile ../../../native/pi/settings.json)
          // {
            lastChangelogVersion = pi.version;
          }
        );
        mcp = jsonFormat.generate "pi-mcp.json" {
          mcpServers = config.waterSeven.pi.mcpServers;
        };
      in
      {
        options.waterSeven.pi.mcpServers = lib.mkOption {
          type = lib.types.attrsOf (lib.types.attrsOf lib.types.anything);
          default = { };
          description = "Host-selected MCP servers exposed through Pi.";
        };

        config = {
          home = {
            packages = [ pi ];

            file = {
              ".pi/agent/settings.json" = {
                source = settings;
                force = true;
              };
              ".pi/agent/keybindings.json" = {
                source = ../../../native/pi/keybindings.json;
                force = true;
              };
              ".pi/agent/agents" = {
                source = "${piResources}/agents";
                force = true;
              };
              ".pi/agent/extensions" = {
                source = "${piResources}/extensions";
                force = true;
              };
              ".pi/agent/node_modules" = {
                source = "${piResources}/node_modules";
                force = true;
              };
              ".pi/agent/prompts/review.md".source = ../../../native/pi/prompts/review.md;
              ".pi/agent/themes" = {
                source = "${piResources}/themes";
                force = true;
              };
            }
            // lib.optionalAttrs (config.waterSeven.pi.mcpServers != { }) {
              ".pi/agent/mcp.json" = {
                source = mcp;
                force = true;
              };
            };
          };

          home.activation.removeLegacyPiCheckout = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
            rm -rf \
              ${lib.escapeShellArg "${config.home.homeDirectory}/.pi/agent/.git"} \
              ${lib.escapeShellArg "${config.home.homeDirectory}/.pi/agent/docs"}
            rm -f \
              ${lib.escapeShellArg "${config.home.homeDirectory}/.pi/agent/.gitignore"} \
              ${lib.escapeShellArg "${config.home.homeDirectory}/.pi/agent/.oxfmtrc.json"} \
              ${lib.escapeShellArg "${config.home.homeDirectory}/.pi/agent/CONTEXT.md"} \
              ${lib.escapeShellArg "${config.home.homeDirectory}/.pi/agent/mise.toml"} \
              ${lib.escapeShellArg "${config.home.homeDirectory}/.pi/agent/package.json"} \
              ${lib.escapeShellArg "${config.home.homeDirectory}/.pi/agent/pnpm-lock.yaml"} \
              ${lib.escapeShellArg "${config.home.homeDirectory}/.pi/agent/pnpm-workspace.yaml"} \
              ${lib.escapeShellArg "${config.home.homeDirectory}/.pi/agent/README.md"} \
              ${lib.escapeShellArg "${config.home.homeDirectory}/.pi/agent/TODO.md"} \
              ${lib.escapeShellArg "${config.home.homeDirectory}/.pi/agent/tsconfig.json"}
          '';
        };
      };

    pi-github.waterSeven.pi.mcpServers.github = githubMcp;

    pi-services.waterSeven.pi.mcpServers = {
      github = githubMcp;
      kibana = {
        url = "https://bm-serverless-ff1baa.kb.eu-central-1.aws.elastic.cloud/api/agent_builder/mcp";
        oauth = {
          clientId = "7gIO4d6GQtGxGFEz7zNNOA";
          callbackPort = 8765;
        };
        description = "Search and analyze data with Elastic Agent Builder tools in the bm-serverless project";
        exposure = "codemode";
      };
      atlassian = {
        url = "https://mcp.atlassian.com/v2/mcp";
        description = "Search and manage Jira and Confluence through Atlassian OAuth";
        exposure = "codemode";
      };
      linear = {
        url = "https://mcp.linear.app/mcp";
        description = "Search and manage Linear issues, projects, and teams through OAuth";
        exposure = "codemode";
      };
      sonarqube = {
        url = "https://api.sonarcloud.io/mcp";
        headers.Authorization = "!printf 'Bearer '; /usr/bin/security find-generic-password -s water-seven.sonarqube -w";
        description = "Inspect and manage SonarQube Cloud resources";
        exposure = "codemode";
      };
    };
  };
}
