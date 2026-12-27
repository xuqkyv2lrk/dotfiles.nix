{ config, pkgs, lib, ... }:
let
  dotfilesCore = "${config.home.homeDirectory}/.dotfiles.core";
  lnCore = path: config.lib.file.mkOutOfStoreSymlink "${dotfilesCore}/${path}";
in
{
  programs.home-manager.enable = true;

  # Clone dotfiles repos on first activation, before symlinks are created
  home.activation.cloneDotfilesCore = lib.hm.dag.entryBefore ["writeBoundary"] ''
    if [ ! -d "${config.home.homeDirectory}/.dotfiles.core" ]; then
      $DRY_RUN_CMD ${pkgs.git}/bin/git clone https://gitlab.com/wd2nf8gqct/dotfiles.core.git \
        "${config.home.homeDirectory}/.dotfiles.core"
    fi
  '';

  home.activation.cloneDoomEmacs = lib.hm.dag.entryBefore ["writeBoundary"] ''
    if [ ! -d "${config.home.homeDirectory}/.emacs.d" ]; then
      $DRY_RUN_CMD ${pkgs.git}/bin/git clone --depth 1 --branch v2.1.1 \
        https://github.com/doomemacs/doomemacs \
        "${config.home.homeDirectory}/.emacs.d" || true
    fi
  '';

  home.activation.doomSync = lib.hm.dag.entryAfter ["writeBoundary"] ''
    DOOM_BIN="${config.home.homeDirectory}/.emacs.d/bin/doom"
    DOOM_PKGS="${config.home.homeDirectory}/.emacs.d/.local/straight"
    if [ -x "$DOOM_BIN" ] && [ ! -d "$DOOM_PKGS" ]; then
      $DRY_RUN_CMD "$DOOM_BIN" sync || true
    fi
  '';

  # Native installer instead of pkgs.claude-code so it self-updates; runs via nix-ld
  home.activation.installClaudeCode = lib.hm.dag.entryAfter ["writeBoundary"] ''
    if [ ! -x "${config.home.homeDirectory}/.local/bin/claude" ]; then
      $DRY_RUN_CMD ${pkgs.curl}/bin/curl -fsSL https://claude.ai/install.sh \
        | $DRY_RUN_CMD ${pkgs.bash}/bin/bash || true
    fi
  '';

  # Native installer so `agy update` works; sed adds --skip-path so it never appends to the
  # stowed .zshrc (.zshenv already puts ~/.local/bin on PATH)
  home.activation.installAntigravityCli = lib.hm.dag.entryAfter ["writeBoundary"] ''
    if [ ! -x "${config.home.homeDirectory}/.local/bin/agy" ]; then
      PATH="${lib.makeBinPath (with pkgs; [ curl gnutar gzip coreutils gnused gnugrep bash ])}:$PATH" \
        $DRY_RUN_CMD ${pkgs.bash}/bin/bash -c \
        'curl -fsSL https://antigravity.google/cli/install.sh \
          | sed "s/\"\$BINARY_PATH\" install/\"\$BINARY_PATH\" install --skip-path --skip-aliases/" \
          | bash' || true
    fi
  '';

  home.activation.cloneDotfilesDi = lib.hm.dag.entryBefore ["writeBoundary"] ''
    if [ ! -d "${config.home.homeDirectory}/.dotfiles.di" ]; then
      $DRY_RUN_CMD ${pkgs.git}/bin/git clone --recurse-submodules \
        https://gitlab.com/wd2nf8gqct/dotfiles.di.git \
        "${config.home.homeDirectory}/.dotfiles.di"
    fi
  '';

  home.activation.cloneUtilityScripts = lib.hm.dag.entryBefore ["writeBoundary"] ''
    if [ ! -d "${config.home.homeDirectory}/utility-scripts" ]; then
      $DRY_RUN_CMD ${pkgs.git}/bin/git clone \
        https://gitlab.com/wd2nf8gqct/utility-scripts.git \
        "${config.home.homeDirectory}/utility-scripts" || true
      if [ -f "${config.home.homeDirectory}/utility-scripts/setup.sh" ]; then
        $DRY_RUN_CMD bash "${config.home.homeDirectory}/utility-scripts/setup.sh" || true
      fi
    fi
  '';

  # dotfiles.core symlinks
  # mkOutOfStoreSymlink points directly to files on disk — edits are live, no rebuild needed
  xdg.configFile."glow".source       = lnCore "glow/.config/glow";
  xdg.configFile."bat".source       = lnCore "bat/.config/bat";
  xdg.configFile."btop".source      = lnCore "btop/.config/btop";
  xdg.configFile."cava".source      = lnCore "cava/.config/cava";
  xdg.configFile."delta".source     = lnCore "delta/.config/delta";
  xdg.configFile."fastfetch".source = lnCore "fastfetch/.config/fastfetch";
  xdg.configFile."ghostty".source   = lnCore "ghostty/.config/ghostty";
  home.file."bin/ghostty-window".source = lnCore "ghostty/bin/ghostty-window";
  # Start ghostty's packaged windowless instance with the session so the first
  # window opens as fast as the rest (ghostty-window asks it over D-Bus)
  xdg.configFile."systemd/user/graphical-session.target.wants/app-com.mitchellh.ghostty.service".source =
    "${pkgs.ghostty}/share/systemd/user/app-com.mitchellh.ghostty.service";
  xdg.configFile."mpd".source       = lnCore "mpd/.config/mpd";
  xdg.configFile."mpv".source       = lnCore "mpv/.config/mpv";
  # Only mpv.conf: the shim writes its login and settings into the same directory
  xdg.configFile."jellyfin-mpv-shim/mpv.conf".source =
    lnCore "jellyfin-mpv-shim/.config/jellyfin-mpv-shim/mpv.conf";
  # Tells the desktop what is playing (MPRIS), for the bar's media panel; force: may already be linked by hand
  xdg.configFile."jellyfin-mpv-shim/scripts/mpris.so" = {
    source = "${pkgs.mpvScripts.mpris}/share/mpv/scripts/mpris.so";
    force = true;
  };
  xdg.configFile."ncmpcpp".source   = lnCore "ncmpcpp/.config/ncmpcpp";
  xdg.configFile."spotatui".source   = lnCore "spotatui/.config/spotatui";
  xdg.configFile."ohmyposh".source  = lnCore "ohmyposh/.config/ohmyposh";
  xdg.configFile."yazi".source      = lnCore "yazi/.config/yazi";
  xdg.configFile."zsh".source       = lnCore "zsh/.config/zsh";

  # Allow unfree packages in nix-shell and other standalone nix commands
  home.file.".config/nixpkgs/config.nix".text = "{ allowUnfree = true; }";

  home.file.".zshrc".source     = lnCore "zsh/.zshrc";
  home.file.".zshenv".source    = lnCore "zsh/.zshenv";
  home.file.".tmux.conf".source = lnCore "tmux/.tmux.conf";
  home.file.".tmux".source      = lnCore "tmux/.tmux";
  home.file.".vimrc".source     = lnCore "vim/.vimrc";
  home.file.".vim".source       = lnCore "vim/.vim";
  home.file.".doom.d".source    = lnCore "doom/.doom.d";
  home.file.".gitconfig".source = lnCore "gitconfig/.gitconfig";
  home.file.".claude".source    = lnCore "claude/.claude";
  # Antigravity reads the same rules; force replaces a link made by hand before the first rebuild
  home.file.".gemini/AGENTS.md" = {
    source = lnCore "claude/.claude/CLAUDE.md";
    force = true;
  };

  xdg.configFile."fontconfig/conf.d/10-dotfiles-fonts.conf".text = ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "fonts.dtd">
    <fontconfig>
      <dir>${config.home.homeDirectory}/.dotfiles.core/fonts/.fonts</dir>
    </fontconfig>
  '';
  home.packages = with pkgs; [
    # unfree — audit list; each package requires allowUnfree in nixpkgs config
    _1password-cli
    _1password-gui
    steam
    steam-run
    # (nvidia drivers are unfree but managed in modules/nixos/hardware/nvidia.nix)

    # browsers & mail
    firefox
    ungoogled-chromium
    thunderbird

    # communication
    signal-desktop

    # terminal emulator
    ghostty

    # password managers
    bitwarden-desktop

    # editors
    emacs
    vim
    tmux

    # media
    (mpv.override { scripts = [ mpvScripts.mpris ]; })
    jellyfin-mpv-shim
    vlc
    # audacity 4.0.0 fails to build on nixpkgs 02c087f (ambiguous 'Type' in its QML cache); restore once fixed
    # audacity
    cava
    mpc
    ncmpcpp
    spotatui
    yt-dlp
    ffmpeg
    ffmpeg-lh
    imagemagick
    feishin
    sshfs
    appimage-run
    libmediainfo

    # rom management
    igir
    mame-tools

    # cli utilities
    bat
    bc
    btop
    cloudflared
    curl
    delta
    dmidecode
    eza
    fastfetch
    fd
    file
    jq
    lm_sensors
    p7zip
    zstd
    ripgrep
    rsync
    unzip
    wget
    wireguard-tools
    wl-clipboard
    yazi
    yq-go

    # development
    gnupg
    pinentry-tty
    cmake
    gcc
    gnumake
    go
    graphviz
    kubectl
    manix
    meson
    nodejs
    openssl
    openssl.dev
    pandoc
    python3
    cargo
    rustc
    rustfmt
    clippy
    rust-analyzer
    shellcheck
    exercism
    bind
    uv

    # devops / infra
    awscli2
    fluxcd
    kubernetes-helm
    opentofu
    sops
    talosctl
    terraform
    terraform-ls

    # shell utilities
    atuin

    dyff
    oh-my-posh

    # virtualisation (GUI tools — services enabled in configuration.nix)
    virt-manager
    virt-viewer
  ];

  home.activation.createWorkingDirs = lib.hm.dag.entryAfter ["writeBoundary"] ''
    for dir in \
      "${config.home.homeDirectory}/bin" \
      "${config.home.homeDirectory}/notes/tome" \
      "${config.home.homeDirectory}/work/priming" \
      "${config.home.homeDirectory}/work/projects" \
      "${config.home.homeDirectory}/work/sandbox"; do
      $DRY_RUN_CMD mkdir -p "$dir"
    done
  '';

  home.activation.vimPlugins = lib.hm.dag.entryAfter ["writeBoundary"] ''
    PLUG_VIM="${config.home.homeDirectory}/.vim/autoload/plug.vim"
    PLUG_DIR="${config.home.homeDirectory}/.vim/plugged"
    if [ ! -f "$PLUG_VIM" ]; then
      $DRY_RUN_CMD ${pkgs.curl}/bin/curl -fLo "$PLUG_VIM" --create-dirs \
        https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim || true
    fi
    if [ ! -d "$PLUG_DIR" ] && [ -f "$PLUG_VIM" ]; then
      $DRY_RUN_CMD ${pkgs.vim}/bin/vim +'PlugInstall --sync' +qa < /dev/null || true
    fi
  '';

  home.activation.tmuxPlugins = lib.hm.dag.entryAfter ["writeBoundary"] ''
    TPM_DIR="${config.home.homeDirectory}/.tmux/plugins/tpm"
    if [ ! -d "$TPM_DIR" ]; then
      $DRY_RUN_CMD ${pkgs.git}/bin/git clone https://github.com/tmux-plugins/tpm "$TPM_DIR"
      TMUX_PLUGIN_MANAGER_PATH="${config.home.homeDirectory}/.tmux/plugins" \
        $DRY_RUN_CMD bash "$TPM_DIR/scripts/install_plugins.sh" || true
    fi
  '';

  home.activation.yaziPackages = lib.hm.dag.entryAfter ["writeBoundary"] ''
    YAZI_PKG="${config.home.homeDirectory}/.config/yazi/package.toml"
    if [ -f "$YAZI_PKG" ]; then
      $DRY_RUN_CMD ${pkgs.yazi}/bin/ya pkg install || true
    fi
  '';

  home.activation.downloadTinyMediaManager = lib.hm.dag.entryAfter ["writeBoundary"] ''
    TMM_DIR="${config.home.homeDirectory}/Downloads/tinyMediaManager"
    TMM_BIN="$TMM_DIR/tinyMediaManager"
    TMM_URL="https://release.tinymediamanager.org/v5/dist/tinyMediaManager-5.3.2-linux-amd64.tar.xz"

    if [ ! -f "$TMM_BIN" ]; then
      $DRY_RUN_CMD mkdir -p "$TMM_DIR"
      tmp=$(${pkgs.coreutils}/bin/mktemp)
      $DRY_RUN_CMD ${pkgs.curl}/bin/curl -fL "$TMM_URL" -o "$tmp" || true
      $DRY_RUN_CMD ${pkgs.gnutar}/bin/tar \
        --use-compress-program="${pkgs.xz}/bin/xz" \
        -x --strip-components=1 -C "$TMM_DIR" -f "$tmp" || true
      $DRY_RUN_CMD rm -f "$tmp"
      [ -f "$TMM_BIN" ] && $DRY_RUN_CMD chmod +x "$TMM_BIN"
    fi
  '';

  services.gpg-agent = {
    enable = true;
    pinentry.package = pkgs.pinentry-tty;
    defaultCacheTtl = 28800;
    maxCacheTtl = 28800;
  };

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  programs.mise.enable = true;

  programs.fzf.enable = true;
  programs.zoxide.enable = true;

  home.sessionVariables = {
    MOZ_ENABLE_WAYLAND = "1";
    NIXOS_OZONE_WL = "1";
    GDK_BACKEND = "wayland";
  };

  # home.sessionVariables only reaches the login shell (hm-session-vars.sh).
  # Wayland-forcing vars must also live in environment.d so systemd user units
  # and all graphical apps (launched by niri, not the shell) inherit them.
  xdg.configFile."koreader/plugins/cwasync.koplugin".source = ../files/cwasync.koplugin;

  xdg.configFile."environment.d/91-wayland-session.conf".text = ''
    GDK_BACKEND=wayland
    NIXOS_OZONE_WL=1
    MOZ_ENABLE_WAYLAND=1
    # GTK4 GPU renderer (ngl/vulkan) crashes with LLVMpipe fallback on NVIDIA;
    # use the stable GL renderer until the upstream bug is resolved.
    GSK_RENDERER=gl
  '';

  # Tell xdg-desktop-portal (and apps like Firefox) to use dark mode
  dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";

  home.file.".local/bin/tinymediamanager" = {
    executable = true;
    text = ''
      #!/bin/sh
      exec env GDK_SCALE=3 _JAVA_OPTIONS="-Dsun.java2d.uiScale=2 -Dprism.vulkan=false -Dprism.order=es2,sw" \
        LD_LIBRARY_PATH="${pkgs.libmediainfo}/lib:${pkgs.libzen}/lib:${pkgs.libxtst}/lib:$LD_LIBRARY_PATH" steam-run \
        "${config.home.homeDirectory}/Downloads/tinyMediaManager/tinyMediaManager" "$@"
    '';
  };

  xdg.desktopEntries.tinymediamanager = {
    name = "tinyMediaManager";
    exec = "tinymediamanager";
    icon = "${config.home.homeDirectory}/Downloads/tinyMediaManager/tmm.png";
    terminal = false;
    categories = [ "AudioVideo" "Video" ];
  };

  services.udiskie = {
    enable = true;
    automount = true;
    notify = true;
    settings = {
      program_options.file_manager = "nautilus";
      notifications = {
        device_added = false;
        device_removed = false;
      };
    };
  };

  services.mpd = {
    enable = true;
    musicDirectory = "~/music";
    extraConfig = ''
      audio_output {
        type "pipewire"
        name "PipeWire"
      }
    '';
  };
}
