{
  description = "LerougeLab : prévisualiser et vérifier le blog";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs = { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      adresse = "https://jerome-lerouge.github.io";
      depot = "lerougelab";

      # Pour chaque type d'ordinateur, les mêmes outils.
      pourChaque = f: lib.genAttrs
        [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" ]
        (systeme: f (outils nixpkgs.legacyPackages.${systeme}));

      outils = pkgs: rec {
        inherit pkgs;

        # Jekyll et ses extensions, aux versions de GitHub Pages.
        jekyll = pkgs.bundlerEnv {
          name = "lerougelab-jekyll";
          ruby = pkgs.ruby_3_4;
          gemdir = ./.;
        };

        # Le site tel que GitHub Pages le publie, rangé sous /lerougelab.
        site = pkgs.runCommand "lerougelab-site"
          {
            nativeBuildInputs = [ jekyll ];
            LANG = "C.UTF-8";
            TZDIR = "${pkgs.tzdata}/share/zoneinfo";
            JEKYLL_ENV = "production";
            PAGES_REPO_NWO = "jerome-lerouge/${depot}";
          } ''
          cp -r --no-preserve=mode ${self} source
          cd source
          echo 'url: ${adresse}' > "$TMPDIR/adresse.yml"
          jekyll build --strict_front_matter \
            --config _config.yml,"$TMPDIR/adresse.yml" \
            --baseurl /${depot} --destination "$out/${depot}"
        '';

        # Liens entre les pages, images et ancres, sans accès à Internet.
        liens = pkgs.runCommand "lerougelab-liens"
          {
            nativeBuildInputs = [ pkgs.lychee ];
            # lychee refuse de démarrer sans certificats, même hors ligne.
            SSL_CERT_FILE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
          } ''
          lychee --offline --no-progress --include-fragments \
            --root-dir ${site} --index-files index.html \
            --remap '${adresse} file://${site}' \
            '${site}/**/*.html'
          touch "$out"
        '';

        # Aperçu qui se recharge à chaque enregistrement.
        apercu = pkgs.writeShellApplication {
          name = "apercu";
          meta.description = "Prévisualiser le blog sur cet ordinateur";
          runtimeInputs = [ jekyll ];
          text = ''
            if [ ! -f _config.yml ]; then
              echo "Lancez cette commande à la racine du dépôt." >&2
              exit 1
            fi
            export LANG=C.UTF-8 TZDIR=${pkgs.tzdata}/share/zoneinfo
            export PAGES_REPO_NWO=jerome-lerouge/${depot}
            exec jekyll serve --livereload --drafts --future \
              --baseurl /${depot} "$@"
          '';
        };

        # Liens vers les autres sites : ils peuvent échouer sans erreur de notre part.
        liens-externes = pkgs.writeShellApplication {
          name = "liens-externes";
          meta.description = "Vérifier les liens vers les autres sites";
          runtimeInputs = [ pkgs.lychee ];
          text = ''
            exec lychee --no-progress --scheme https --scheme http \
              --exclude '^${adresse}/${depot}' \
              --root-dir ${site} --max-retries 2 --timeout 20 \
              "$@" '${site}/**/*.html'
          '';
        };
      };

      programme = p: {
        type = "app";
        program = lib.getExe p;
        meta.description = p.meta.description;
      };
    in
    {
      packages = pourChaque (o: { default = o.site; });
      checks = pourChaque (o: { inherit (o) site liens; });
      apps = pourChaque (o: {
        default = programme o.apercu;
        liens-externes = programme o.liens-externes;
      });
      devShells = pourChaque (o: {
        default = o.pkgs.mkShell { packages = [ o.jekyll o.pkgs.lychee o.pkgs.bundix ]; };
      });
    };
}
