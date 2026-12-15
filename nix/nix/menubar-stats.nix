# Menu bar activity monitor.
#
# Enable per machine with `dotfiles.menubarStats.enable = true;`.
#
# Menu bar items:
#   Load avg  1-minute load average + sparkline (SwiftBar plugin,
#             ./menubar-loadavg.sh); colored against the core count
#   CPU       line chart + load % as a number, colored by utilization (Stats)
#   RAM       line chart + % used, colored by memory pressure (Stats)
#             (green normal / yellow warning / red critical)
#   Network   upload/download chart (Stats)
#
# Stats (github.com/exelban/Stats) draws CPU, RAM and network. It only shows
# load average inside its CPU dropdown, not in the menu bar, so that item is a
# SwiftBar (github.com/swiftbar/SwiftBar) plugin instead.
#
# Preferences for both apps are written one key at a time with `defaults
# write` on every switch: they win over each app's own settings window, but
# keys not listed (widget positions, popup options) are left alone. Not using
# targets.darwin.defaults, because it runs `defaults import`, which replaces
# the whole domain and would wipe those. Stats key names come from its source
# (v2.12.7): `<Module>_widget` lists the active widgets, and
# `<Module>_<widget>_<setting>` configures each one.
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.dotfiles.menubarStats;
  la = cfg.loadAverage;

  # Relative to $HOME; SwiftBar follows the symlink Home Manager puts here.
  pluginDir = "Library/Application Support/SwiftBar/Plugins";
  pluginDirAbs = "${config.home.homeDirectory}/${pluginDir}";

  defaultsWrite = domain: key: value: let
    typed =
      if builtins.isBool value
      then "-bool ${lib.boolToString value}"
      else "-string ${lib.escapeShellArg value}";
  in "run /usr/bin/defaults write ${domain} ${lib.escapeShellArg key} ${typed}";

  # Restarting an app when a switch changed what it reads at launch takes two
  # activation steps: `snapshot` records that state, `applyAndRestart` writes
  # `settings` to `domain` and restarts the app if the state then differs.
  # `extraState` is a shell command whose output also counts as state (e.g.
  # where the plugin symlink points). Both steps run in one bash script, so
  # the snapshot can sit in an earlier step than the apply.
  snapshot = {
    name,
    domain,
    extraState ? "true",
    ...
  }: ''
    # Each part may fail on first install (no domain, no plugin dir yet), and
    # the activation script runs under `set -eu -o pipefail`.
    ${name}State() { { /usr/bin/defaults export ${domain} - 2>/dev/null || true; ${extraState} || true; } | /usr/bin/shasum; }
    ${name}Before=$(${name}State)
  '';

  applyAndRestart = {
    name,
    domain,
    settings,
    process,
    agent,
    ...
  }: ''
    ${lib.concatStringsSep "\n" (lib.mapAttrsToList (defaultsWrite domain) settings)}
    if [[ "$(${name}State)" != "''$${name}Before" ]] && /usr/bin/pgrep -qx ${process}; then
      verboseEcho "${process} settings changed; restarting ${process}"
      ${
      if cfg.startAtLogin
      then "run /bin/launchctl kickstart -k gui/$(id -u)/org.nix-community.home.${agent} || true"
      else "run /usr/bin/pkill -x ${process} || true"
    }
    fi
  '';

  loginAgent = app: binary: {
    enable = true;
    config = {
      ProgramArguments = ["${app}/Contents/MacOS/${binary}"];
      RunAtLoad = true;
      # Restart after a crash, but stay quit if quit from the menu.
      KeepAlive.SuccessfulExit = false;
      ProcessType = "Interactive";
    };
  };
in {
  options.dotfiles.menubarStats = {
    enable = lib.mkEnableOption "the menu bar activity monitor (Stats, plus a SwiftBar load-average graph)";

    package = lib.mkPackageOption pkgs "stats" {};

    startAtLogin = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Start Stats (and SwiftBar, if the load-average graph is on) at login
        with launchd agents. The apps' own "Start at login" toggles register
        the app's Nix store path, which changes on every update, so leave
        those off and use this instead.
      '';
    };

    settings = lib.mkOption {
      type = with lib.types; attrsOf (either bool str);
      description = ''
        Keys written to the eu.exelban.Stats defaults domain on every switch.
        Set a key here to override one of the defaults or add another.
      '';
      default = {};
    };

    loadAverage = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Show a load-average sparkline in the menu bar via SwiftBar.";
      };

      package = lib.mkPackageOption pkgs "swiftbar" {};

      interval = lib.mkOption {
        type = lib.types.ints.positive;
        default = 10;
        description = "Seconds between samples. macOS recomputes load average every 5s.";
      };

      samples = lib.mkOption {
        type = lib.types.ints.positive;
        default = 20;
        description = "Samples in the sparkline (one character each).";
      };
    };
  };

  config = lib.mkIf cfg.enable (lib.mkMerge [
    {
      assertions = [
        {
          assertion = pkgs.stdenv.isDarwin;
          message = "dotfiles.menubarStats is macOS-only.";
        }
      ];

      home.packages = [cfg.package];

      launchd.agents.stats = lib.mkIf cfg.startAtLogin (loginAgent "${cfg.package}/Applications/Stats.app" "Stats");

      dotfiles.menubarStats.settings = lib.mapAttrs (_: lib.mkDefault) {
        # Stats erases its whole preferences domain at launch when `version` is
        # missing (Stats/helpers.swift, parseVersion), which would discard
        # everything below on first run. Pre-seeding it prevents that.
        version = cfg.package.version;
        # Skip the first-run setup window; Nix owns the config and updates.
        setupProcess = true;
        update-interval = "Never";

        # Modules: only CPU, RAM and Network in the menu bar.
        CPU_state = true;
        RAM_state = true;
        Network_state = true;
        Disk_state = false;
        Battery_state = false;
        GPU_state = false;
        Sensors_state = false;
        Bluetooth_state = false;
        Clock_state = false;

        # CPU: graph with the load number beside it.
        CPU_widget = "line_chart";
        CPU_line_chart_value = true;
        CPU_line_chart_color = "utilization";
        CPU_line_chart_label = true;

        # RAM: graph with % used; color tracks memory pressure.
        RAM_widget = "line_chart";
        RAM_line_chart_value = true;
        RAM_line_chart_color = "pressure";
        RAM_line_chart_label = true;

        # Network: in/out chart.
        Network_widget = "network_chart";
        Network_network_chart_label = true;
      };

      # Stats reads its preferences once at launch, so restart it when a switch
      # changed any of them. Runs before setupLaunchAgents so that on a first
      # install Stats starts with its preferences (and `version`) in place.
      home.activation.menubarStats = lib.hm.dag.entryBetween ["setupLaunchAgents"] ["writeBoundary"] (let
        app = {
          name = "stats";
          domain = "eu.exelban.Stats";
          settings = cfg.settings;
          process = "Stats";
          agent = "stats";
        };
      in
        snapshot app + applyAndRestart app);
    }

    (lib.mkIf la.enable {
      home.packages = [la.package];

      # SwiftBar takes the refresh mode from the plugin's metadata (streamable),
      # so the interval in the filename is only a label.
      home.file."${pluginDir}/loadavg.${toString la.interval}s.sh".source = pkgs.writeScript "loadavg.sh" (
        builtins.replaceStrings
        ["#!/usr/bin/env bash" "interval=\${LOADAVG_INTERVAL:-10}" "width=\${LOADAVG_WIDTH:-20}"]
        ["#!${pkgs.bash}/bin/bash" "interval=${toString la.interval}" "width=${toString la.samples}"]
        (builtins.readFile ./menubar-loadavg.sh)
      );

      launchd.agents.swiftbar = lib.mkIf cfg.startAtLogin (loginAgent "${la.package}/Applications/SwiftBar.app" "SwiftBar");

      # SwiftBar asks for a plugin folder on first launch unless one is set.
      # Restart it when its settings or the plugin script change: the running
      # plugin process keeps executing the old script otherwise. The snapshot
      # runs before linkGeneration, which is what repoints the plugin symlink.
      home.activation = let
        app = {
          name = "swiftbar";
          domain = "com.ameba.SwiftBar";
          settings = {
            PluginDirectory = pluginDirAbs;
            MakePluginExecutable = false;
            SUEnableAutomaticChecks = false;
          };
          process = "SwiftBar";
          agent = "swiftbar";
          extraState = "/usr/bin/readlink ${lib.escapeShellArg pluginDirAbs}/* 2>/dev/null";
        };
      in {
        menubarLoadAverageSnapshot = lib.hm.dag.entryBetween ["linkGeneration"] ["writeBoundary"] (snapshot app);
        # Before setupLaunchAgents, so a first launch finds PluginDirectory set.
        menubarLoadAverage = lib.hm.dag.entryBetween ["setupLaunchAgents"] ["linkGeneration"] (applyAndRestart app);
      };
    })
  ]);
}
