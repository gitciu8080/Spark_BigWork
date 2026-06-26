#!/bin/bash
set -e

echo "=== Kafka Broker 启动 ==="

# 动态替换 ZooKeeper 连接地址（避免 sed -i 在 Windows 挂载卷上报错）
sed "s|zookeeper.connect=.*|zookeeper.connect=${ZK_CONNECT}|" ${KAFKA_HOME}/config/server.properties > /tmp/server.properties
cat /tmp/server.properties > ${KAFKA_HOME}/config/server.properties
rm -f /tmp/server.properties

echo "ZooKeeper 连接: ${ZK_CONNECT}"
echo "Kafka 监听: ${KAFKA_ADVERTISED_LISTENERS}"

# 启动 Kafka
${KAFKA_HOME}/bin/kafka-server-start.sh ${KAFKA_HOME}/config/server.properties
