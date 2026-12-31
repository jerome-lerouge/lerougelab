# LerougeLab

Sources du blog publié sur **https://jerome-lerouge.github.io/lerougelab/**.

## Articles

- [Remplacer une Livebox 5 par un UDM Pro avec un module GPON LEOX](https://jerome-lerouge.github.io/lerougelab/articles/remplacer-livebox5-udm-pro-leox/)

## Ajouter un article

1. Créez un fichier `_posts/AAAA-MM-JJ-nom-de-l-article.md`.
2. Commencez-le par cet en-tête, puis écrivez l'article en Markdown, sans répéter le titre :

```yaml
---
title: "Titre de l'article"
description: "Résumé d'une phrase, affiché sur la page d'accueil."
---
```

3. Envoyez-le sur la branche `main`. Le site se met à jour en une à deux minutes.

Un article daté dans le futur n'apparaît pas avant une nouvelle publication faite après cette date.

Rangez les images dans `images/` et appelez-les ainsi :

```liquid
![Description]({{ '/images/mon-image.svg' | relative_url }})
```

Le titre et la description du blog se changent dans `_config.yml`, et la page de présentation dans `a-propos.md`.

Les articles annoncés sont dans `a-venir.html`. Quand l'un d'eux est publié, retirez-le de cette page.

## Prévisualiser et vérifier avec Nix

Il faut [Nix](https://nixos.org/download/) avec les flakes activés. Sous NixOS, ajoutez à la configuration :

```nix
nix.settings.experimental-features = [ "nix-command" "flakes" ];
```

Puis, à la racine du dépôt :

| Commande | Effet |
|---|---|
| `nix run` | Affiche le blog sur http://localhost:4000/lerougelab/ et recharge la page à chaque enregistrement. Les brouillons (`_drafts/`) et les articles datés dans le futur sont visibles. |
| `nix flake check -L` | Construit le site et vérifie les liens entre les pages, les images et les ancres. |
| `nix run .#liens-externes` | Vérifie les liens vers les autres sites. |

Nix ne voit que les fichiers connus de Git : faites `git add` sur un nouvel article avant `nix flake check`.

GitHub lance la même vérification à chaque envoi, et contrôle les liens externes chaque lundi.

Pour suivre une nouvelle version de [GitHub Pages](https://pages.github.com/versions/), changez le numéro dans `Gemfile`, puis lancez `nix develop -c sh -c 'BUNDLE_FORCE_RUBY_PLATFORM=true bundix -l'`.

## Licence

Le contenu de ce dépôt est publié sous [licence MIT](LICENSE).
