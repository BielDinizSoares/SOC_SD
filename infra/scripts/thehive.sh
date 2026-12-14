#!/bin/bash
set -euxo pipefail

curl -fsSL https://get.docker.com | sh
sysctl -w vm.max_map_count=262144
echo "vm.max_map_count=262144" >> /etc/sysctl.conf

mkdir -p /opt/soc
cd /opt/soc
SECRET=$(openssl rand -hex 32)

cat > docker-compose.yml <<EOF
services:
  cassandra:
    image: cassandra:4.1
    environment:
      MAX_HEAP_SIZE: 1G
      HEAP_NEWSIZE: 256M
      CASSANDRA_CLUSTER_NAME: thp
    volumes: [ "cassandra:/var/lib/cassandra" ]
    restart: unless-stopped

  elasticsearch:
    image: elasticsearch:7.17.25
    environment:
      discovery.type: single-node
      xpack.security.enabled: "false"
      ES_JAVA_OPTS: "-Xms2g -Xmx2g"
    volumes: [ "es:/usr/share/elasticsearch/data" ]
    restart: unless-stopped

  thehive:
    image: strangebee/thehive:5.4
    depends_on: [ cassandra, elasticsearch ]
    ports: [ "9000:9000" ]
    environment:
      JVM_OPTS: "-Xms1g -Xmx2g"
    command: >
      --secret $SECRET
      --cql-hostnames cassandra
      --index-backend elasticsearch
      --es-hostnames elasticsearch
    volumes: [ "thehive:/opt/thp/thehive/files" ]
    restart: unless-stopped

volumes:
  cassandra: {}
  es: {}
  thehive: {}
EOF

docker compose up -d
