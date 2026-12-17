#!/bin/bash
# Tests du TP DNS : à lancer depuis client1.
# Chaque test affiche OK ou ECHEC d'après le résultat réel de dig.
ok(){ echo "[OK]     $1"; }
ko(){ echo "[ECHEC]  $1"; }
eq(){ [ "$2" = "$3" ] && ok "$1" || ko "$1 (attendu: $2 / obtenu: $3)"; }

eq "A srv-web"          "192.168.10.20"          "$(dig @192.168.10.10 srv-web.groupe10.lab +short)"
eq "CNAME ssh"          "srv-web.groupe10.lab."  "$(dig @192.168.10.10 ssh.groupe10.lab CNAME +short)"
eq "CNAME novnc"        "srv-web.groupe10.lab."  "$(dig @192.168.10.10 novnc.groupe10.lab CNAME +short)"
eq "MX"                 "10 mail.groupe10.lab."  "$(dig @192.168.10.10 groupe10.lab MX +short)"
eq "TXT SPF"            '"v=spf1 mx -all"'       "$(dig @192.168.10.10 groupe10.lab TXT +short)"
eq "PTR 192.168.10.20"  "srv-web.groupe10.lab."  "$(dig @192.168.10.10 -x 192.168.10.20 +short)"
eq "PTR 192.168.10.10"  "ns1.groupe10.lab."      "$(dig @192.168.10.10 -x 192.168.10.10 +short)"
eq "ns2 répond (secondaire)" "192.168.10.20"     "$(dig @192.168.10.11 srv-web.groupe10.lab +short)"
eq "version BIND masquée"    '"non communiquee"' "$(dig @192.168.10.10 version.bind chaos txt +short)"

if dig @192.168.10.10 groupe10.lab AXFR | grep -q "Transfer failed"; then
  ok "AXFR refusé sans clé TSIG"
else
  ko "AXFR refusé sans clé TSIG"
fi
