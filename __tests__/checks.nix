{
  pkgs,
  home-manager,
  neovimModule,
}:
let
  home = home-manager.lib.homeManagerConfiguration {
    inherit pkgs;
    modules = [
      neovimModule
      {
        home.username = "editor";
        home.homeDirectory = if pkgs.stdenv.hostPlatform.isDarwin then "/Users/editor" else "/home/editor";
        home.stateVersion = "26.05";
        neovimConfiguration = {
          wallpaperThemeDirectory = "/editor-theme";
          obsidianWorkspaceName = "Notes";
          obsidianVaultDirectory = "/editor-vault";
        };
      }
    ];
  };
  inherit (home.config) programs;
in
{
  home-manager =
    assert programs.neovim.enable && programs.neovim.viAlias && programs.neovim.vimAlias;
    assert programs.neovim.sideloadInitLua && programs.neovim.withPython3 && programs.neovim.withRuby;
    assert builtins.elem "/editor-theme" programs.neovim.extraWrapperArgs;
    assert builtins.elem "/editor-vault" programs.neovim.extraWrapperArgs;
    assert builtins.hasAttr "nvim/site/spell/pt.utf-8.spl" home.config.xdg.dataFile;
    assert builtins.hasAttr "nvim/KEYMAPS_POLICY.md" home.config.xdg.dataFile;
    home.config.home.file.".config/nvim".source;

  neovim-tests =
    pkgs.runCommand "neovim-tests"
      {
        nativeBuildInputs = [
          pkgs.neovim
          (pkgs.python3.withPackages (pythonPackages: [ pythonPackages.pytest ]))
        ];
      }
      ''
        export HOME="$TMPDIR/home"
        mkdir -p "$HOME"
        cd ${../.}
        pytest -q -p no:cacheprovider __tests__
        touch "$out"
      '';
}
