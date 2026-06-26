#!/bin/bash
set -e

echo "=== Spark Client 启动 (on YARN 模式) ==="
echo "Spark Home: ${SPARK_HOME}"
echo "Hadoop Config: ${HADOOP_CONF_DIR}"
echo "YARN ResourceManager: hadoop-namenode"

# 验证 HDFS 可访问
echo "验证 HDFS 连接..."
until hdfs dfs -ls / >/dev/null 2>&1; do
    echo "等待 HDFS 就绪..."
    sleep 5
done
echo "HDFS 已就绪"

echo ""
echo "============================================"
echo " Spark Client 已就绪"
echo " 提交作业示例:"
echo "   spark-submit --master yarn --deploy-mode cluster \\"
echo "                --class org.apache.spark.examples.SparkPi \\"
echo "                ${SPARK_HOME}/examples/jars/spark-examples_2.12-${SPARK_VERSION}.jar 10"
echo "============================================"
echo ""

# 保持容器运行，等待手动提交作业
tail -f /dev/null
