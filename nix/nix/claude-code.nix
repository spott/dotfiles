{
  pkgs,
  lib,
  config,
  ...
}: let
  cfg = config.dotfiles.claude-code;
in {
  options.dotfiles.claude-code = {
    allowDangerousMode = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether to skip the dangerous mode permission prompt.";
    };
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.claude-code;
      description = "The claude-code package to install.";
    };
  };

  config = {
    programs.claude-code = {
      enable = true;
      package = cfg.package;
      context = ../pi/lede.md;

      settings = {
        skipDangerousModePermissionPrompt = cfg.allowDangerousMode;
        # vim key bindings in the prompt (same as /vim, but declarative)
        editorMode = "vim";
        # default model for new sessions (alias for the current Opus)
        model = "opus";
        # follow the terminal's light/dark background
        theme = "auto";
        # When a plan usage limit is hit, wait for the reset and continue the
        # task (interactive sessions only; up to three times in a row, and
        # only while the session stays open). This is already the default;
        # it is stated here because settings.json is a read-only Nix link,
        # so toggling it in /config would not stick.
        autoContinueAtUsageLimit = true;
        # auto-compact against a 1M-token window instead of the model's default
        autoCompactWindow = 1000000;
        statusLine = {
          type = "command";
          # the script is installed into configDir below; configDir is not
          # ~/.claude everywhere (orchard workspaces move it to ~/work/.claude)
          command = "${config.programs.claude-code.configDir}/statusline.sh";
        };
        hooks = {
          Notification = [
            {
              matcher = "permission_prompt|idle_prompt";
              hooks = [
                {
                  type = "command";
                  command = ''jq -r '"Claude Code waiting: \(.cwd) on '$(hostname)'"' | curl -s -d @- https://ntfy.sc.spott.us/claude'';
                }
              ];
            }
          ];
        };
      };

      agents = {
        "codebase-analyzer" = ./claude-code/agents/codebase-analyzer.md;
        "codebase-locator" = ./claude-code/agents/codebase-locator.md;
      };

      commands = {
        "create-pr-personal" = ./claude-code/commands/create-pr-personal.md;
        "plan" = ./claude-code/commands/plan.md;
        "research" = ./claude-code/commands/research.md;
      };
    };

    programs.zsh.shellAliases.claude = "LD_LIBRARY_PATH= command claude";

    # force the settings file to be overwritten. Keyed on configDir (an absolute
    # path) so it merges with the module's own entry instead of conflicting.
    home.file."${config.programs.claude-code.configDir}/settings.json".force = true;

    home.file."${config.programs.claude-code.configDir}/statusline.sh" = {
      source = ./claude-code/statusline.sh;
      executable = true;
    };
  };
}
