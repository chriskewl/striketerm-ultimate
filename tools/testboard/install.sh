#!/bin/sh
# STU Test Board installer: run as root inside a Debian 12+ or Ubuntu 22.04+
# container or VM (a Proxmox LXC is fine).
#
#   curl -fsSL https://raw.githubusercontent.com/chriskewl/striketerm-ultimate/main/tools/testboard/install.sh | sh
#
# It installs python3, lrzsz and gkermit, puts the board in /opt/stu-testboard,
# its files in /var/lib/stu-testboard, and runs it as the systemd service
# stu-testboard (user stutest) on ports 6464 (telnet) and 6465 (raw TCP).
# Run it again to update the board; your settings stay.
set -eu

BASE=https://raw.githubusercontent.com/chriskewl/striketerm-ultimate/main/tools/testboard
APP=/opt/stu-testboard
DATA=/var/lib/stu-testboard
TELNET_PORT=${TELNET_PORT:-6464}
RAW_PORT=${RAW_PORT:-6465}

[ "$(id -u)" = 0 ] || { echo "Run this as root."; exit 1; }

echo "== Packages"
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get install -y -q python3 lrzsz gkermit curl ca-certificates

echo "== The board"
id stutest >/dev/null 2>&1 || useradd --system --home-dir "$DATA" --shell /usr/sbin/nologin stutest
mkdir -p "$APP" "$DATA"
curl -fsSL "$BASE/testboard.py" -o "$APP/testboard.py.new"
python3 -c "import ast,sys; ast.parse(open(sys.argv[1]).read())" "$APP/testboard.py.new"
mv "$APP/testboard.py.new" "$APP/testboard.py"
chmod 755 "$APP/testboard.py"
chown -R stutest:stutest "$DATA"

echo "== The service"
cat > /etc/systemd/system/stu-testboard.service <<EOF
[Unit]
Description=STU Test Board (StrikeTerm Ultimate file transfer tests)
After=network-online.target
Wants=network-online.target

[Service]
User=stutest
Group=stutest
ExecStart=/usr/bin/python3 $APP/testboard.py --data $DATA --telnet-port $TELNET_PORT --raw-port $RAW_PORT
Restart=always
RestartSec=3
NoNewPrivileges=yes
ProtectSystem=strict
ProtectHome=yes
PrivateTmp=yes
ReadWritePaths=$DATA

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable stu-testboard >/dev/null 2>&1
systemctl restart stu-testboard
sleep 2

echo "== Check"
if systemctl is-active --quiet stu-testboard; then
    IP=$(hostname -I 2>/dev/null | awk '{print $1}')
    echo "Running. From StrikeTerm: ${IP:-this machine's address} port $TELNET_PORT (telnet) or $RAW_PORT (raw)."
    echo "Its log: journalctl -u stu-testboard -f"
else
    echo "It didn't start. The log:"
    journalctl -u stu-testboard -n 30 --no-pager
    exit 1
fi
