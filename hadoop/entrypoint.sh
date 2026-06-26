#!/bin/bash
set -e

# 启动 SSH 服务
service ssh start

# 配置 SSH 免密（同一镜像的容器密钥相同，自动互信）
chmod 600 /root/.ssh/id_rsa 2>/dev/null || true
chmod 600 /root/.ssh/authorized_keys 2>/dev/null || true

echo "=== Hadoop 节点启动: ${SERVICE_ROLE} ==="

if [ "${SERVICE_ROLE}" = "namenode" ]; then
    # 等待所有 DataNode 就绪（SSH 可达）
    for host in hadoop-datanode1 hadoop-datanode2; do
        echo "等待 ${host} SSH 就绪..."
        until ssh -o StrictHostKeyChecking=no -o ConnectTimeout=2 root@${host} "echo ok" 2>/dev/null; do
            sleep 3
        done
        echo "${host} SSH 已就绪"
    done

    # 格式化 NameNode（仅首次）
    if [ ! -d /hadoop/dfs/name/current ]; then
        echo "首次启动，格式化 HDFS..."
        hdfs namenode -format -force
    fi

    echo "启动 NameNode..."
    hdfs --daemon start namenode
    echo "启动 YARN ResourceManager..."
    yarn --daemon start resourcemanager

elif [ "${SERVICE_ROLE}" = "datanode" ]; then
    # 等待 NameNode SSH 就绪
    echo "等待 hadoop-namenode SSH 就绪..."
    until ssh -o StrictHostKeyChecking=no -o ConnectTimeout=2 root@hadoop-namenode "echo ok" 2>/dev/null; do
        sleep 3
    done
    echo "hadoop-namenode SSH 已就绪"

    echo "启动 DataNode..."
    hdfs --daemon start datanode
    echo "启动 YARN NodeManager..."
    yarn --daemon start nodemanager
fi

echo "=== ${SERVICE_ROLE} 启动完成 ==="

# 保持容器运行
tail -f /dev/null
