pkgs:
pkgs.runCommand "oxygen-cursors-${pkgs.kdePackages.oxygen.version}" {} ''
  mkdir -p $out/share/icons
  tar -xJf ${pkgs.kdePackages.oxygen.src} -C $out/share/icons --strip-components=2 --wildcards '*/cursors/Oxygen_*'
''
