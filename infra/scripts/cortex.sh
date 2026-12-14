#!/bin/bash
set -euxo pipefail

curl -fsSL https://get.docker.com | sh
sysctl -w vm.max_map_count=262144
echo "vm.max_map_count=262144" >> /etc/sysctl.conf

mkdir -p /opt/soc /tmp/cortex-jobs
cd /opt/soc

cat > docker-compose.yml <<'EOF'
services:
  elasticsearch:
    image: elasticsearch:7.17.25
    environment:
      discovery.type: single-node
      xpack.security.enabled: "false"
      ES_JAVA_OPTS: "-Xms2g -Xmx2g"
    volumes: [ "es:/usr/share/elasticsearch/data" ]
    restart: unless-stopped

  cortex:
    image: thehiveproject/cortex:3.1.8
    depends_on: [ elasticsearch ]
    ports: [ "9001:9001" ]
    environment:
      job_directory: /tmp/cortex-jobs
    command: --es-uri http://elasticsearch:9200
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
      - /tmp/cortex-jobs:/tmp/cortex-jobs
    restart: unless-stopped

volumes:
  es: {}
EOF

docker compose up -d
