#!/bin/bash
mkdir -p /var/log/xray
touch /var/log/xray/access.log /var/log/xray/error.log
chown -R xray:xray /var/log/xray 2>/dev/null
chmod -R 755 /var/log/xray
if [ -f /etc/xray/xray.crt ] && [ -f /etc/xray/xray.key ]; then
  cat /etc/xray/xray.crt /etc/xray/xray.key > /etc/haproxy/hap.pem
  chmod 644 /etc/xray/xray.crt /etc/xray/xray.key /etc/haproxy/hap.pem
fi
grep -rl "Arya Blitar" /usr/local/sbin 2>/dev/null | xargs sed -i 's/Arya Blitar/Usmuni Alghazali/g'
grep -rl "08145" /usr/local/sbin 2>/dev/null | xargs sed -i -E 's/08145[0-9]+/085964078601/g'
systemctl restart xray haproxy nginx
