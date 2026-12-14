#!/bin/bash
set -euo pipefail

WAZUH_MANAGER=${1:?uso: sudo ./sensor.sh <ip-publico-do-wazuh> [interface]}
IFACE=${2:-$(ip -o -4 route show to default | awk '{print $5; exit}')}
WAZUH_VERSION=4.14.11-1
export DEBIAN_FRONTEND=noninteractive

echo 'deb http://download.opensuse.org/repositories/security:/zeek/xUbuntu_24.04/ /' > /etc/apt/sources.list.d/zeek.list
curl -fsSL https://download.opensuse.org/repositories/security:zeek/xUbuntu_24.04/Release.key | gpg --dearmor --yes -o /etc/apt/trusted.gpg.d/zeek.gpg

curl -fsSL https://packages.wazuh.com/key/GPG-KEY-WAZUH | gpg --dearmor --yes -o /usr/share/keyrings/wazuh.gpg
echo 'deb [signed-by=/usr/share/keyrings/wazuh.gpg] https://packages.wazuh.com/4.x/apt/ stable main' > /etc/apt/sources.list.d/wazuh.list

apt-get update
apt-get install -y zeek
WAZUH_MANAGER=$WAZUH_MANAGER WAZUH_AGENT_NAME=cliente-pc apt-get install -y wazuh-agent=$WAZUH_VERSION
apt-mark hold wazuh-agent

sed -i "s/^interface=.*/interface=$IFACE/" /opt/zeek/etc/node.cfg
LOCAL=/opt/zeek/share/zeek/site/local.zeek
grep -q json-logs $LOCAL || printf '@load policy/tuning/json-logs.zeek\nredef ignore_checksums = T;\n' >> $LOCAL
/opt/zeek/bin/zeekctl deploy

grep -q zeek/logs /var/ossec/etc/ossec.conf || {
  echo '<ossec_config>'
  for log in conn dns http ssl files notice; do
    echo "  <localfile><log_format>json</log_format><location>/opt/zeek/logs/current/$log.log</location></localfile>"
  done
  echo '</ossec_config>'
} >> /var/ossec/etc/ossec.conf

systemctl daemon-reload
systemctl enable wazuh-agent
systemctl restart wazuh-agent
