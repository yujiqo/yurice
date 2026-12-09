self: {
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.programs.yurice;
  packages = import ./packages.nix;
  inherit (pkgs.stdenv.hostPlatform) isLinux isDarwin;

  liveCheckout = builtins.isString cfg.configDir;

  link = rel: {recursive ? false}:
    if liveCheckout
    then {
      source = config.lib.file.mkOutOfStoreSymlink "${cfg.configDir}/${rel}";
      force = true;
    }
    else {
      source = cfg.configDir + "/${rel}";
      inherit recursive;
      force = true;
    };

  wallpapers = builtins.path {
    name = "yurice-wallpapers";
    path = self + "/wallpapers";
  };

  noTitlebarButtons = builtins.readFile ../dist/gtk/settings.ini;

  office = cfg.desktop.libreofficePackage;

  sushiLibreoffice = pkgs.replaceVarsWith {
    name = "libreoffice";
    src = ../dist/sushi-libreoffice.py;
    dir = "bin";
    isExecutable = true;
    replacements = {
      python = "${office.unwrapped.python}/bin/python3";
      program = "${office.unwrapped}/lib/libreoffice/program";
    };
  };

  sushi =
    if office == null
    then pkgs.sushi
    else
      pkgs.sushi.overrideAttrs (old: {
        preFixup =
          (old.preFixup or "")
          + ''
            gappsWrapperArgs+=(--prefix PATH : ${sushiLibreoffice}/bin)
          '';
      });

  wallpaperSync = pkgs.writeShellApplication {
    name = "yurice-sync";
    runtimeInputs = [pkgs.matugen];
    text =
      ''
        matugen_config="${toString cfg.configDir}/matugen/config.toml"
      ''
      + builtins.readFile ../dist/darwin-wallpaper-sync.sh;
  };
in {
  options.programs.yurice = {
    desktop.enable = lib.mkEnableOption "the yurice desktop (niri, quickshell, matugen theming)";

    desktop.quickshellPackage = lib.mkPackageOption pkgs "quickshell" {};

    desktop.libreofficePackage = lib.mkPackageOption pkgs "libreoffice" {
      nullable = true;
      default = null;
      extraDescription = ''
        When set, this LibreOffice runs in the background as yurice-office.service,
        and Nautilus previews (sushi) of docx, pptx and other office files go
        through it instead of starting LibreOffice for every file.
      '';
    };

    terminal.enable = lib.mkEnableOption "the yurice terminal setup (kitty, fish, starship, tmux, neovim, lazygit, fastfetch)";

    wallpaperSync.enable = lib.mkEnableOption "regenerating the matugen palette whenever the macOS wallpaper changes";

    configDir = lib.mkOption {
      type = lib.types.either lib.types.path lib.types.str;
      default = self + "/config";
      defaultText = lib.literalExpression ''inputs.yurice + "/config"'';
      example = "/home/user/src/yurice/config";
      description = ''
        Where the yurice configs are linked from. A path (the default) links
        immutable copies from the nix store. A string is treated as a mutable
        checkout and linked with mkOutOfStoreSymlink, so edits apply live.
      '';
    };
  };

  config = lib.mkMerge [
    {
      assertions = [
        {
          assertion = cfg.desktop.enable -> isLinux;
          message = "programs.yurice.desktop is Linux only.";
        }
        {
          assertion = cfg.wallpaperSync.enable -> isDarwin;
          message = "programs.yurice.wallpaperSync is macOS only. On Linux the desktop does this itself.";
        }
      ];
    }

    (lib.mkIf (cfg.desktop.enable || cfg.terminal.enable) {
      fonts.fontconfig.enable = true;

      xdg.configFile."yurice/custom" = lib.mkIf liveCheckout (link "custom" {});

      home.activation.yuriceCustomDir = lib.mkIf (!liveCheckout) (lib.hm.dag.entryAfter ["writeBoundary"] ''
        if [ ! -e "${config.xdg.configHome}/yurice/custom" ]; then
          run mkdir -p "${config.xdg.configHome}/yurice/custom"
        fi
      '');
    })

    (lib.mkIf (cfg.desktop.enable && isLinux) {
      home.packages = [cfg.desktop.quickshellPackage] ++ packages.desktop pkgs;

      xdg.configFile = {
        "niri" = link "niri" {};
        "quickshell" = link "quickshell" {};
        "matugen" = link "matugen" {};
        "gtk-3.0/settings.ini".text = noTitlebarButtons;
        "gtk-4.0/settings.ini".text = noTitlebarButtons;
      };

      home.activation.yuriceWallpapers = lib.hm.dag.entryAfter ["writeBoundary"] ''
        run ${pkgs.runtimeShell} ${../dist/seed-wallpapers.sh} ${wallpapers} "${config.home.homeDirectory}/Pictures/Wallpapers"
      '';

      services.cliphist = {
        enable = true;
        allowImages = true;
      };

      services.polkit-gnome.enable = true;

      dbus.packages = [sushi];

      systemd.user.services.yurice-office = lib.mkIf (office != null) {
        Unit = {
          Description = "LibreOffice for yurice's office file previews";
          PartOf = ["graphical-session.target"];
          After = ["graphical-session.target"];
        };
        Service = {
          ExecStart = ''${office}/bin/soffice --headless --invisible --nologo --norestore --nodefault -env:UserInstallation=file://%C/yurice/libreoffice "--accept=pipe,name=yurice-office;urp;"'';
          Restart = "on-failure";
          TimeoutStopSec = 5;
        };
        Install.WantedBy = ["graphical-session.target"];
      };

      systemd.user.sessionVariables.GST_PLUGIN_SYSTEM_PATH_1_0 = "${pkgs.gst_all_1.gst-libav}/lib/gstreamer-1.0";
      xdg.dataFile."sushi/viewers/markdown.js".source = pkgs.replaceVars ../dist/sushi-markdown.js {
        cmark = "${pkgs.cmark-gfm}/bin/cmark-gfm";
      };

      dconf.settings = {
        "org/gnome/desktop/interface".icon-theme = "Adwaita";
        "org/gnome/desktop/wm/preferences".button-layout = ":";
        "org/blueman/general".plugin-list = ["!ConnectionNotifier"];
      };
    })

    (lib.mkIf cfg.terminal.enable {
      home.packages = packages.terminal pkgs;

      xdg.configFile = {
        "kitty/kitty.conf" = link "kitty/kitty.conf" {};
        "kitty/current-theme.conf" = link "kitty/current-theme.conf" {};
        "kitty/kitty.local.conf".text = lib.mkDefault "shell ${pkgs.fish}/bin/fish\n";
        "fish" = link "fish" {recursive = true;};
        "starship.toml" = link "starship/starship.toml" {};
        "tmux" = link "tmux" {recursive = true;};
        "nvim" = link "nvim" {recursive = true;};
        "lazygit" = link "lazygit" {recursive = true;};
        "fastfetch" = link "fastfetch" {};
      };

      home.file.".lesskey" = link "less/key" {};
    })

    (lib.mkIf cfg.wallpaperSync.enable {
      home.packages = [pkgs.matugen wallpaperSync];

      launchd.agents.yurice-matugen = {
        enable = true;
        config = {
          ProgramArguments = [(lib.getExe wallpaperSync)];
          WatchPaths = ["${config.home.homeDirectory}/Library/Application Support/com.apple.wallpaper/Store/Index.plist"];
          RunAtLoad = true;
          ThrottleInterval = 5;
          EnvironmentVariables.PATH = lib.concatStringsSep ":" [
            "${config.home.profileDirectory}/bin"
            "${config.home.homeDirectory}/.nix-profile/bin"
            "/opt/homebrew/bin"
            "/usr/bin"
            "/bin"
            "/usr/sbin"
            "/sbin"
          ];
          StandardOutPath = "${config.home.homeDirectory}/Library/Logs/yurice-matugen.log";
          StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/yurice-matugen.log";
        };
      };
    })
  ];
}
