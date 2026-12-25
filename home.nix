{ config, lib, pkgs, codex-nix, herdr-nix, mattpocock-skills, ... }:

{
  home.username = "emag";
  home.homeDirectory = "/home/emag";

  home.stateVersion = "26.05";

  home.packages = with pkgs; [
    gh
    just
    ((jetbrains-toolbox.override {
      # Use JetBrains' download endpoint to obtain the required CDN redirect.
      fetchzip = args: pkgs.fetchzip (args // {
        url = builtins.replaceStrings
          [ "https://download-cdn.jetbrains.com/" ]
          [ "https://download.jetbrains.com/" ]
          args.url;
      });
    }).overrideAttrs (oldAttrs: {
      # Give GNOME a direct path to Toolbox's bundled icon.
      buildCommand = oldAttrs.buildCommand + ''
        substituteInPlace "$out/share/applications/jetbrains-toolbox.desktop" \
          --replace-fail "Icon=jetbrains-toolbox" \
          "Icon=$out/share/pixmaps/jetbrains-toolbox.png"
      '';
    }))
    (google-chrome.overrideAttrs (oldAttrs: {
      # Give GNOME a direct path to Chrome's icon instead of a theme lookup.
      postFixup = (oldAttrs.postFixup or "") + ''
        substituteInPlace \
          "$out/share/applications/google-chrome.desktop" \
          "$out/share/applications/com.google.Chrome.desktop" \
          --replace-fail "Icon=google-chrome" \
          "Icon=$out/share/icons/hicolor/256x256/apps/google-chrome.png"
      '';
    }))
    wl-clipboard
    libnotify # notify-send for herdr's system notifications.
    claude-code
    codex-nix.packages.${pkgs.stdenv.hostPlatform.system}.default
    herdr-nix.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  # grill-with-docs composes grilling and domain-modeling.
  home.file = {
    ".agents/skills/grill-with-docs".source =
      "${mattpocock-skills}/skills/engineering/grill-with-docs";
    ".agents/skills/grilling".source =
      "${mattpocock-skills}/skills/productivity/grilling";
    ".agents/skills/domain-modeling".source =
      "${mattpocock-skills}/skills/engineering/domain-modeling";
  };

  # Shell prompt
  programs.zsh = {
    enable = true;
    defaultKeymap = "emacs";
    autocd = true;
  };
  programs.starship = {
    enable = true;
    enableZshIntegration = true;
  };
  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    nix-direnv.enable = true;
  };

  # Git
  programs.git = {
    enable = true;

    settings = {
      user.name = "emag";
      user.email = "1188893+emag@users.noreply.github.com";
      init.defaultBranch = "main";
    };
  };

  # Vim
  programs.vim = {
    enable = true;
    defaultEditor = true;
  };

  # Keep Mozc's config writable while enforcing half-width spaces at activation.
  home.activation.mozcHalfWidthSpace = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${pkgs.python3}/bin/python3 ${pkgs.writeText "mozc-half-width-space.py" ''
      import os
      from pathlib import Path

      path = Path(${builtins.toJSON "${config.xdg.configHome}/mozc/config1.db"})
      data = path.read_bytes() if path.exists() else b""
      # Config.space_character_form: protobuf field 47, enum HALF_WIDTH = 2.
      # Singular protobuf fields use the last value; retain all other settings.
      setting = bytes([0xf8, 0x02, 0x02])
      if not data.endswith(setting):
          path.parent.mkdir(parents=True, exist_ok=True)
          with path.open("ab") as stream:
              stream.write(setting)
          os.chmod(path, 0o600)
    ''}
  '';

  # GNOME user settings
  dconf.settings = {
    "org/gnome/desktop/interface" = {
      monospace-font-name = "JetBrainsMono Nerd Font Mono 11";
    };

    "org/gnome/desktop/wm/preferences" = {
      audible-bell = false;
    };

    "org/gnome/desktop/input-sources" = {
      xkb-options = [ "ctrl:nocaps" ];
    };
  };

  # Let Home Manager manage itself.
  programs.home-manager.enable = true;
}
