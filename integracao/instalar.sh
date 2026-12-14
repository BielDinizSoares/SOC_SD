#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

API_KEY=${1:-}
TF=${TF:-terraform}
WAZUH=$($TF -chdir=../infra output -raw wazuh_ip)
THEHIVE_URL=$($TF -chdir=../infra output -raw thehive_interno)
SSH_OPTS=(-i ~/.ssh/soc-lab -o StrictHostKeyChecking=accept-new)

scp "${SSH_OPTS[@]}" -q -r wazuh "ubuntu@$WAZUH:/tmp/integracao"
ssh "${SSH_OPTS[@]}" "ubuntu@$WAZUH" sudo bash /tmp/integracao/configurar.sh "$THEHIVE_URL" "$API_KEY"

if [ -n "$API_KEY" ]; then
  echo "Regras e integracao com o TheHive ($THEHIVE_URL) instaladas no Wazuh."
else
  echo "Regras instaladas. Rode de novo com a API key do TheHive para ativar a integracao."
fi
