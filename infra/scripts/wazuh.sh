#!/bin/bash
set -euxo pipefail
cd /root

curl -sfO https://packages.wazuh.com/4.14/wazuh-install.sh
bash wazuh-install.sh -a -i

sed -i 's/^-Xms.*/-Xms2g/; s/^-Xmx.*/-Xmx2g/' /etc/wazuh-indexer/jvm.options
systemctl restart wazuh-indexer
