#!/bin/bash
set -euo pipefail

THEHIVE_URL=${1:-}
API_KEY=${2:-}
CONF=/var/ossec/etc/ossec.conf
SRC=/tmp/integracao

install -m 750 -o root -g wazuh $SRC/custom-thehive $SRC/custom-thehive.py /var/ossec/integrations/
install -m 660 -o wazuh -g wazuh $SRC/zeek_rules.xml /var/ossec/etc/rules/zeek_rules.xml
install -m 660 -o wazuh -g wazuh $SRC/dominios-maliciosos /var/ossec/etc/lists/dominios-maliciosos
install -m 660 -o wazuh -g wazuh $SRC/hashes-maliciosos /var/ossec/etc/lists/hashes-maliciosos

grep -q 'lists/dominios-maliciosos' $CONF ||
  sed -i '0,/<\/ruleset>/s||  <list>etc/lists/dominios-maliciosos</list>\n  </ruleset>|' $CONF

grep -q 'lists/hashes-maliciosos' $CONF ||
  sed -i '0,/<\/ruleset>/s||  <list>etc/lists/hashes-maliciosos</list>\n  </ruleset>|' $CONF

sed -i '/<!-- thehive -->/,/<!-- \/thehive -->/d' $CONF
if [ -n "$API_KEY" ]; then
  cat >> $CONF <<XML
<!-- thehive -->
<ossec_config>
  <integration>
    <name>custom-thehive</name>
    <hook_url>$THEHIVE_URL</hook_url>
    <api_key>$API_KEY</api_key>
    <level>10</level>
    <alert_format>json</alert_format>
  </integration>
</ossec_config>
<!-- /thehive -->
XML
fi

systemctl restart wazuh-manager
rm -rf $SRC
