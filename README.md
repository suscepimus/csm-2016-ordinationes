# csm-2016-ordinationes

Pièces grégoriennes pour les ordinations de la Communauté Saint-Martin en 2016.

## usage

- déroulé complet des pièces : `make main`
- partitions sans marges : `make sansmarges` (une page par pièce, à la taille de la partition ; largeur réglée par `\scorewidth` dans `src/sansmarges.tex`)
- toutes les cibles : `make all`
- nettoyage des fichiers auxiliaires : `make clean`

## Compilation

Les maîtres sont dans `src/` ; chaque cible produit son PDF dans `out/`. `make audit` vérifie une fois le setup et écrit `config/audit.log`. `make clean` efface les fichiers de travail (jamais les PDF), `make clean-pdf` efface les rendus de `out/`. Les versions sont déclarées dans `config/config.mk`.

## Dépendances

TeX Live 2020 (`lualatex`, `gregorio` 5.2.1), paquets TeX `gregoriotex`, `fontspec`, `geometry`, `libertine`, `babel`. Neumes en Greciliae, la fonte livrée avec Gregorio : pas de Mechtildis.

## Particularités

`gabc/` contient trois versions du Veni Creator (`HY-VeniCreator`, `-Romain`, `-Solesmes`) ; seule la version de Solesmes est appelée par `src/main.tex`.

## Archives

`archives/` conserve ce qu'on veut garder inchangé. Les rendus TeX portent un préfixe `AAAA-MM-JJ_` tiré de leur date de génération ; les PDF produits hors de ce dépôt (QuarkXPress, Acrobat Distiller) gardent leur nom.
