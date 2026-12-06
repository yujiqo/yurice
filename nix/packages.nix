{
  desktop = pkgs:
    with pkgs; [
      xwayland-satellite
      matugen
      cliphist
      wl-clipboard
      wtype
      libqalculate
      playerctl
      brightnessctl
      imagemagick
      realesrgan-ncnn-vulkan
      libnotify
      curl
      dconf
      nautilus
      gnome-disk-utility
      ffmpegthumbnailer
      adw-gtk3
      adwaita-icon-theme
      (import ./oxygen-cursors.nix pkgs)
      unzip
      material-symbols
      nerd-fonts.agave
    ];

  terminal = pkgs:
    with pkgs; [
      kitty
      fish
      starship
      tmux
      neovim
      lazygit
      fastfetch
      git
      eza
      bat
      btop
      ripgrep
      fd
      fzf
      rsync
      imagemagick
      ghostscript
      nerd-fonts.agave
    ];
}
