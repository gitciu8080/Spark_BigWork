#!/bin/bash
set -e

echo "=== ZooKeeper 节点启动: myid=${ZK_MYID} ==="

# 写入 myid
echo "${ZK_MYID}" > /data/zookeeper/myid

# 启动 ZooKeeper
${ZK_HOME}/bin/zkServer.sh start-foreground
