#!/bin/bash
# Règles ufw des serveurs DNS (ns1 et ns2) : SSH + port 53 limité au réseau du TP
sudo ufw allow 22/tcp
sudo ufw allow from 192.168.10.0/24 to any port 53 proto udp
sudo ufw allow from 192.168.10.0/24 to any port 53 proto tcp

# Suppression des règles 53 ouvertes à tout le monde (si elles existent)
sudo ufw delete allow 53/tcp
sudo ufw delete allow 53/udp

sudo ufw --force enable
sudo ufw status verbose
