#!/bin/bash
mkdir -p /var/log/xray
touch /var/log/xray/access.log /var/log/xray/error.log
chown -R xray:xray /var/log/xray 2>/dev/null
chmod -R 755 /var/log/xray
if [ -f /etc/xray/xray.crt ] && [ -f /etc/xray/xray.key ]; then
  cat /etc/xray/xray.crt /etc/xray/xray.key > /etc/haproxy/hap.pem
  chmod 644 /etc/xray/xray.crt /etc/xray/xray.key /etc/haproxy/hap.pem
fi
systemctl restart xray haproxy nginx
