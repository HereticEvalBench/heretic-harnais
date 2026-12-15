# L'image du harnais gelé Heretic Eval Bench (gel v2.2),
# publiée sur GHCR : ghcr.io/hereticevalbench/harnais.
#
# Le contenu lourd ne vit PAS dans ce dépôt git : le paquet du
# harnais pèse 920 092 688 octets (binaires officiels llama.cpp
# build b12992 et leurs bibliothèques CUDA, code du banc gelé
# v2.2, roues python de `datasets`). Au moment du build, ce
# Dockerfile télécharge le paquet publié sur notre propre
# serveur et VÉRIFIE son empreinte SHA-256, exactement celle
# que la plateforme épingle dans
# plateforme/plateforme/calcul/harnais_dist.py et que le mode
# amorce du pod vérifie déjà en production. Le paquet publié
# est donc la seule source de vérité du contenu ; ce dépôt ne
# porte que la recette de l'image.
#
# Le résultat est fonctionnellement identique au mode amorce
# prouvé le 15 décembre 2026 : mêmes paquets système que le
# Dockerfile d'origine (plateforme/plateforme/calcul/harnais/),
# même arbre /opt/harnais (le paquet porte un dossier racine
# harnais/, aplani à l'extraction, comme l'amorce AMORCE_POD),
# même point d'entrée.
FROM ubuntu:24.04

ARG HARNAIS_URL=https://app.hereticeval.com/harnais/harnais-v2.2.tar.gz
ARG HARNAIS_SHA256=000e887de219b63d97fe830812b46a7e98590346ec5f7f506c6fcfd36aa94180

LABEL org.opencontainers.image.source="https://github.com/HereticEvalBench/heretic-harnais" \
      org.opencontainers.image.description="Harnais gelé Heretic Eval Bench (gel v2.2) : banc de mesure, llama.cpp b12992, juge épinglé." \
      com.hereticeval.harnais.paquet-sha256="000e887de219b63d97fe830812b46a7e98590346ec5f7f506c6fcfd36aa94180"

RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y \
      python3 python3-venv curl ca-certificates libgomp1 \
 && rm -rf /var/lib/apt/lists/*

# Téléchargement, vérification d'empreinte et extraction dans
# une seule couche : l'archive ne persiste dans aucune couche
# de l'image finale.
RUN curl -fsSL "$HARNAIS_URL" -o /tmp/harnais.tar.gz \
 && echo "$HARNAIS_SHA256  /tmp/harnais.tar.gz" | sha256sum -c - \
 && mkdir -p /opt/harnais \
 && tar -xzf /tmp/harnais.tar.gz -C /opt/harnais --strip-components=1 \
 && rm /tmp/harnais.tar.gz \
 && test -f /opt/harnais/point_entree.py \
 && test -f /opt/harnais/MANIFESTE-HARNAIS.json \
 && test -x /opt/harnais/llama/llama-server \
 && test -x /opt/harnais/llama/llama-perplexity

ENV HERETIC_DOSSIER_TRAVAIL=/workspace
EXPOSE 8090

ENTRYPOINT ["python3", "/opt/harnais/point_entree.py"]
