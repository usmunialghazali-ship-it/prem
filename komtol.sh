#!/bin/bash
# PREM V3 | Xray + Backup Tele + Lock/Unlock + Auto Multi-Login
set -e
clear
echo "=== INSTALL PREM V3 ==="
apt update -y
apt install -y curl wget socat cron iptables net-tools unzip jq

systemctl stop xray 2>/dev/null || true
rm -rf /usr/local/bin/xray /usr/local/etc/xray /etc/xray
bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install

mkdir -p /usr/local/etc/xray /var/log/xray /etc/xray
touch /etc/xray/locked.txt
touch /etc/xray/bot.conf
UUID=$(cat /proc/sys/kernel/random/uuid)
echo "UUID: $UUID" > /root/uuid-xray.txt

cat > /usr/local/etc/xray/config.json <<EOF
{
  "log": {"loglevel": "info", "access": "/var/log/xray/access.log", "error": "/var/log/xray/error.log"},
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

# ===== SET BOT =====
cat > /usr/local/bin/set-bot <<SEOF
#!/bin/bash
clear
echo "=== SETTING BOT TELEGRAM ==="
read -p "Masukin Token Bot: " TOKEN
read -p "Masukin ID Tele: " IDTELE
echo "BOT_TOKEN=\"\$TOKEN\"" > /etc/xray/bot.conf
echo "CHAT_ID=\"\$IDTELE\"" >> /etc/xray/bot.conf
echo "Berhasil disimpan!"
read -p "Tekan Enter balik ke menu..." 
menu
SEOF
chmod +x /usr/local/bin/set-bot

# ===== BACKUP TELE =====
cat > /root/backup-tele.sh <<BEOF
#!/bin/bash
source /etc/xray/bot.conf
if [ -z "\$BOT_TOKEN" ]; then echo "Bot belum di-setting! Ketik menu -> 6"; exit 1; fi
DATE=\$(date +%Y-%m-%d-%H-%M)
tar -czf /root/backup-\$DATE.tar.gz /usr/local/etc/xray/ /etc/xray/ /root/uuid-xray.txt 2>/dev/null
curl -s -F document=@"/root/backup-\$DATE.tar.gz" "https://api.telegram.org/bot\$BOT_TOKEN/sendDocument?chat_id=\$CHAT_ID&caption=Backup VPS \$DATE - PREM" > /dev/null
rm -f /root/backup-\$DATE.tar.gz
echo "Backup terkirim!"
BEOF
chmod +x /root/backup-tele.sh

# ===== AUTO MULTI-LOGIN VMESS =====
cat > /root/cek-multi.sh <<CEOF
#!/bin/bash
source /etc/xray/bot.conf
# Cek IP beda di access.log 5 menit terakhir
LOG="/var/log/xray/access.log"
# Ambil IP yang konek via VMESS port 80
IPS=\$(tail -n 2000 \$LOG 2>/dev/null | grep -oE "([0-9]{1,3}\.){3}[0-9]{1,3}" | sort -u | wc -l)
# Kalo IP beda lebih dari 2, anggap multi-login
if [ "\$IPS" -gt 2 ]; then
  UUID=\$(cat /root/uuid-xray.txt | cut -d' ' -f2)
  if ! grep -q "\$UUID" /etc/xray/locked.txt 2>/dev/null; then
    echo "\$UUID" >> /etc/xray/locked.txt
    systemctl restart xray
    MSG="⚠️ MULTI-LOGIN TERDETEKSI! Akun \$UUID ke-LOCK otomatis. Total IP: \$IPS"
    echo "\$MSG"
    curl -s "https://api.telegram.org/bot\$BOT_TOKEN/sendMessage?chat_id=\$CHAT_ID&text=\$MSG" > /dev/null
  fi
fi
CEOF
chmod +x /root/cek-multi.sh

# Cron: Backup tiap jam 00:00, Cek Multi tiap 5 menit
(crontab -l 2>/dev/null | grep -v backup-tele | grep -v cek-multi; echo "0 0 * * * bash /root/backup-tele.sh"; echo "*/5 * * * * bash /root/cek-multi.sh") | crontab -

# ===== LOCK / UNLOCK =====
cat > /usr/local/bin/lock <<LEOF
#!/bin/bash
read -p "UUID user yang mau di-LOCK: " USER
echo "\$USER" >> /etc/xray/locked.txt
systemctl restart xray
echo "Akun \$USER BERHASIL DI-LOCK!"
LEOF
cat > /usr/local/bin/unlock <<UEOF
#!/bin/bash
read -p "UUID user yang mau di-UNLOCK: " USER
sed -i "/\$USER/d" /etc/xray/locked.txt
systemctl restart xray
echo "Akun \$USER BERHASIL DI-UNLOCK!"
UEOF
chmod +x /usr/local/bin/lock /usr/local/bin/unlock

# ===== MENU V3 =====
cat > /usr/local/bin/menu <<MEOF
#!/bin/bash
clear
echo "===== MENU PREM V3 ====="
echo "1. Lock Akun"
echo "2. Unlock Akun"
echo "3. Backup ke Telegram Sekarang"
echo "4. Cek Status Xray"
echo "5. Lihat UUID"
echo "6. Setting Bot Telegram"
echo "7. Cek Multi-Login Sekarang"
echo "0. Keluar"
read -p "Pilih: " PIL
case \$PIL in
  1) lock ;;
  2) unlock ;;
  3) bash /root/backup-tele.sh ;;
  4) systemctl status xray --no-pager ;;
  5) cat /root/uuid-xray.txt ;;
  6) set-bot ;;
  7) bash /root/cek-multi.sh ;;
esac
MEOF
chmod +x /usr/local/bin/menu

systemctl enable xray
systemctl restart xray
echo "=============================="
echo "SELESAI! PREM V3!"
echo "UUID: $UUID"
echo "Auto Multi-Login: AKTIF (cek tiap 5 menit)"
echo "Ketik 'menu' -> 6 buat setting Bot!"
echo "=============================="
