#!/usr/bin/env bash
# Lit la MAC, le modèle et les options DHCP de la Livebox. Ne modifie rien.
# Usage : nix-shell -p curl jq --run "bash lire-livebox.sh"
# Appels repris du code de GO-BOX : https://github.com/Stoufiler/GO-BOX
IP=${1:-192.168.1.1}
J=$(mktemp); trap 'rm -f "$J"' EXIT
read -rsp "Mot de passe d'administration de la Livebox : " MDP; echo
api() { curl -sS -m 30 --noproxy "${IP%%:*}" -b "$J" -c "$J" -H "Content-Type: application/x-sah-ws-4-call+json" "$@" "http://$IP/ws"; }
CTX=$(jq -n --arg p "$MDP" '{service:"sah.Device.Information",method:"createContext",parameters:{applicationName:"webui",username:"admin",password:$p}}' \
  | api -H "Authorization: X-Sah-Login" -d @- | jq -r '.data.contextID // empty')
[ -n "$CTX" ] || { echo "Connexion refusée : vérifie le mot de passe et l'adresse $IP."; exit 1; }
lire() { api -H "X-Context: $CTX" -d "$1"; }
texte() { printf '%b' "$(sed 's/../\\x&/g' <<<"$1")"; }

DHCP=$(lire '{"service":"NeMo.Intf.data","method":"getMIBs","parameters":{"mibs":"dhcp"}}')
opt() { jq -r --arg n "$1" '.status.dhcp.dhcp_data.SentOption[$n].Value // empty' <<<"$DHCP"; }
O77=$(opt 77)
# Le premier octet de l'option 77 est la longueur du texte : on le retire.
[ -n "$O77" ] && [ "$((16#${O77:0:2}))" -eq "$((${#O77} / 2 - 1))" ] && O77=${O77:2}

echo "Modèle    : $(lire '{"service":"DeviceInfo","method":"get","parameters":{}}' | jq -r '.status.ProductClass // empty')"
echo "MAC       : $(lire '{"service":"NMC","method":"getWANStatus","parameters":{}}' | jq -r '.data.MACAddress // empty')"
echo "VLAN      : $(lire '{"service":"NeMo.Intf.data","method":"getFirstParameter","parameters":{"name":"VLANID"}}' | jq -r '.status // empty')"
echo "Option 60 : $(texte "$(opt 60)")"
echo "Option 77 : $(texte "$O77")"
echo "Option 90 : $(opt 90 | sed 's/../&:/g; s/:$//')"
