{
  config,
  lib,
  pkgs,
  ...
}:
let
  settings = config.neovimConfiguration;
  configurationSource = ./program-configuration;
  liveCheckoutPath = pkgs.liveCheckoutPath or (path: "${path}");
  configurationTarget = ".config/nvim";
  stateDirectory = "${config.xdg.stateHome}/nvim/configuration";
  mutableAssets =
    map
      (
        name:
        let
          source = builtins.path {
            path = configurationSource + "/${name}";
            name = "neovim-${name}";
          };
        in
        {
          inherit name source;
          destination = "${stateDirectory}/${builtins.baseNameOf source}/${name}";
        }
      )
      [
        "lazy-lock.json"
        "lazyvim.json"
        "spell"
      ];
  configuration = pkgs.runCommand "neovim-configuration" { } ''
    mkdir -p "$out"
    ${lib.concatMapStringsSep "\n" (
      name: "ln -s ${lib.escapeShellArg (liveCheckoutPath (configurationSource + "/${name}"))} \"$out/\""
    ) (builtins.attrNames (builtins.readDir configurationSource))}
    ${lib.concatMapStringsSep "\n" (
      asset: "ln -sfn ${lib.escapeShellArg asset.destination} \"$out/${asset.name}\""
    ) mutableAssets}
  '';

  lspServersAndTooling = with pkgs; [
    lua-language-server
    stylua

    pyright
    ruff

    nixd
    nixfmt
    statix
    deadnix

    typescript-language-server
    prettier
    eslint
    vscode-langservers-extracted

    rust-analyzer

    gopls
    go
    gotools

    bash-language-server

    marksman

    terraform-ls

    jdt-language-server
    jdk21

    fd
    ripgrep
    tree-sitter
    gcc
  ];

  javaEightHome = "${pkgs.jdk8.home}";

  pdfViewerTooling = with pkgs; [
    imagemagick
    ghostscript
    poppler-utils
  ];

  brazilianPortugueseSpellFile = pkgs.fetchurl {
    url = "https://ftp.nluug.nl/pub/vim/runtime/spell/pt.utf-8.spl";
    hash = "sha256-Pl/BALaVG3g8+zOGraQ8s5g5VT4E+qQVr1z1vV1qtjs=";
  };
in
{
  options.neovimConfiguration = {
    wallpaperThemeDirectory = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Directory providing theme/colors.toml and the theme.name change signal.";
    };
    obsidianWorkspaceName = lib.mkOption {
      type = lib.types.str;
      default = "default";
      description = "Name of the Obsidian workspace shown by Neovim.";
    };
    obsidianVaultDirectory = lib.mkOption {
      type = lib.types.str;
      default = "${config.home.homeDirectory}/vault";
      description = "Default Obsidian vault directory when OBSIDIAN_HOME is unset.";
    };
  };

  config = {
    home.file.${configurationTarget}.source = configuration;

    home.activation.seedNeovimConfigurationState =
      lib.hm.dag.entryBetween [ "linkGeneration" ] [ "writeBoundary" ]
        ''
          ${lib.concatMapStringsSep "\n" (
            asset:
            let
              previous = "${config.home.homeDirectory}/${configurationTarget}/${asset.name}";
            in
            "[ -e ${lib.escapeShellArg asset.destination} ] || run ${pkgs.python3}/bin/python3 ${./scripts/seed-configuration-state.py} "
            + lib.escapeShellArgs [
              stateDirectory
              asset.source
              previous
              asset.destination
            ]
          ) mutableAssets}
        '';

    xdg.dataFile = {
      "nvim/site/spell/pt.utf-8.spl".source = brazilianPortugueseSpellFile;
      "nvim/KEYMAPS_POLICY.md".source = config.lib.file.mkOutOfStoreSymlink (
        liveCheckoutPath ./KEYMAPS_POLICY.md
      );
    };

    programs.neovim = {
      enable = true;
      extraPackages = pdfViewerTooling;
      viAlias = true;
      vimAlias = true;
      withPython3 = true;
      withRuby = true;
      sideloadInitLua = true;
      extraWrapperArgs = [
        "--set"
        "JAVA_8_HOME"
        javaEightHome
        "--set"
        "NEOVIM_OBSIDIAN_WORKSPACE"
        settings.obsidianWorkspaceName
        "--set"
        "NEOVIM_OBSIDIAN_VAULT"
        settings.obsidianVaultDirectory
        "--suffix"
        "PATH"
        ":"
        (lib.makeBinPath [
          pkgs.git
          pkgs.gh
          pkgs.glab
          pkgs.lazygit
        ])
      ]
      ++ lib.optionals (settings.wallpaperThemeDirectory != null) [
        "--set"
        "NEOVIM_WALLPAPER_THEME_DIRECTORY"
        settings.wallpaperThemeDirectory
      ];
    };

    home.packages = lspServersAndTooling;
  };
}
