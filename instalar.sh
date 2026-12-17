#!/bin/bash
# Instala o robô Blocks Fit num servidor Ubuntu. Uso:
#   bash <(curl -fsSL https://raw.githubusercontent.com/rodrigoberaweb/agenda-academia/main/instalar.sh)
set -e
[ "$(id -u)" = 0 ] || { echo "Rode como root."; exit 1; }
echo "== Robô Blocks Fit: instalação =="
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq && apt-get install -y -qq git python3 ca-certificates >/dev/null
timedatectl set-timezone America/Sao_Paulo || true

perg() { local v; read -r -p "$1: " v </dev/tty; echo "$v"; }
oculto() { local v; read -r -p "$1: " v </dev/tty; echo "$v"; }

while true; do
  TOKEN=$(oculto "Cole a chave do GitHub e dê Enter" | tr -d '[:space:]')
  rm -rf /opt/robo
  if [ -n "$TOKEN" ] && git clone -q "https://x-access-token:${TOKEN}@github.com/rodrigoberaweb/robo-blocksfit.git" /opt/robo 2>/dev/null; then
    clear; echo "Chave OK, robô baixado."; break
  fi
  echo "Chave não funcionou (vazia ou errada). Tente de novo."
done
chmod 700 /opt/robo

EMAIL_R=$(perg "E-mail do Blocks Fit do Rodrigo"); SENHA_R=$(oculto "Senha do Blocks Fit do Rodrigo")
EMAIL_A=$(perg "E-mail do Blocks Fit da Aline");  SENHA_A=$(oculto "Senha do Blocks Fit da Aline")

umask 077
{
  printf 'BLOCKSFIT_EMAIL=%s\nBLOCKSFIT_SENHA=%s\n' "$EMAIL_R" "$SENHA_R"
  printf 'BLOCKSFIT_EMAIL_ALINE=%s\nBLOCKSFIT_SENHA_ALINE=%s\n' "$EMAIL_A" "$SENHA_A"
  cat /opt/robo/vps/ntfy.env
  printf 'ROBO_ESTADO=/var/lib/robo/estado.json\nROBO_JANELA_MIN=3\nPYTHONUNBUFFERED=1\n'
} > /etc/robo-blocksfit.env
mkdir -p /var/lib/robo
clear

echo "== Testando login (vocês vão receber um aviso no ntfy) =="
set -a; . /etc/robo-blocksfit.env; set +a
( cd /opt/robo && python3 checkin.py teste ) | tail -n 30

cp /opt/robo/vps/robo-blocksfit.service /opt/robo/vps/robo-blocksfit.timer /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now robo-blocksfit.timer
sleep 2
echo "== Pronto =="
systemctl list-timers robo-blocksfit.timer --no-pager | head -3
echo "Para ver o que o robô fez: journalctl -u robo-blocksfit -n 30 --no-pager"
