#!/bin/bash
# KOMTOL - Install Xray Anti Error
apt update -y
apt install -y curl wget socat cron iptables net-tools unzip
systemctl stop xray 2>/dev/null || true
rm -rf /usr/local/bin/xray /usr/local/etc/xray /etc/xray
bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install
mkdir -p /usr/local/etc/xray /var/log/xray
UUID=$(cat /proc/sys/kernel/random/uuid)
echo "UUID: $UUID" > /root/uuid-xray.txt
cat > /usr/local/etc/xray/config.json <<EOF
{
  "log": {"loglevel": "warning", "access": "/var/log/xray/access.log", "error": "/var/log/xray/error.log"},
  "inbounds": [
    {"port": 443, "protocol": "vless", "settings": {"clients": [{"id": "$UUID", "flow": "xtls-rprx-vision"}], "decryption": "none"}, "streamSettings": {"network": "tcp", "security": "tls", "tlsSettings": {"certificates": [{"certificateFile": "/usr/local/etc/xray/xray.crt", "keyFile": "/usr/local/etc/xray/xray.key"}]}}},
    {"port": 80, "protocol": "vmess", "settings": {"clients": [{"id": "$UUID", "alterId": 0}]}, "streamSettings": {"network": "ws", "wsSettings": {"path": "/vmess"}}}
  ],
  "outbounds": [{"protocol": "freedom", "tag": "direct"}]
}
EOF
openssl req -x509 -newkey rsa:2048 -keyout /usr/local/etc/xray/xray.key -out /usr/local/etc/xray/xray.crt -days 365 -nodes -subj "/CN=localhost"
iptables -I INPUT -p tcp --dport 80 -j ACCEPT
iptables -I INPUT -p tcp --dport 443 -j ACCEPT
systemctl enable xray
systemctl restart xray
echo "INSTALL SELESAI! UUID: $UUID"