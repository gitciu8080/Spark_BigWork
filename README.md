# Spark 大数据实训环境

基于 Docker Compose 一键搭建的大数据实训集群，包含 **Hadoop、ZooKeeper、Kafka、Spark、Redis、MySQL** 共 **10 个容器**。

## 组件清单

| 组件 | 版本 | 节点数 | 端口 |
|------|------|--------|------|
| Hadoop | 3.3.6 | 3（1 NN + 2 DN） | 9870 (HDFS), 8088 (YARN) |
| ZooKeeper | 3.8.4 | 3 | 2181 |
| Kafka | 2.4.1 | 1 | 9092 |
| Spark | 3.3.0 | 1（YARN client） | — |
| Redis | 7-alpine | 1 | 6379 |
| MySQL | 8.0 | 1 | 3306 |

## 快速启动

```bash
# 1. 启动所有容器
docker-compose up -d

# 2. 查看状态
docker-compose ps

# 3. Spark 提交作业（示例）
docker exec spark-client spark-submit \
  --master yarn --deploy-mode client \
  --class org.apache.spark.examples.SparkPi \
  /opt/spark/examples/jars/spark-examples_2.12-3.3.0.jar 10
```

## 目录结构

```
实训/
├── docker-compose.yml      # 总编排
├── .env                    # 外置配置（IP、密码等）
├── hadoop/Dockerfile       # Hadoop 镜像
├── zookeeper/Dockerfile    # ZooKeeper 镜像
├── kafka/Dockerfile        # Kafka 镜像
├── spark/Dockerfile        # Spark 镜像（含 Hadoop 客户端）
├── config/                 # 各组件配置文件
│   ├── hadoop/             # core-site / hdfs-site / yarn-site / mapred-site / workers
│   ├── zookeeper/          # zoo.cfg × 3
│   ├── kafka/              # server.properties
│   ├── spark/              # spark-defaults.conf / spark-env.sh
│   ├── redis/              # redis.conf
│   └── mysql/              # my.cnf
├── HDFS/                   # HDFS 持久化数据（namenode / datanode1 / datanode2）
└── data/                   # ZK / Kafka / Redis / MySQL 持久化数据
```

## 容器内连接地址

从 `spark-client` 容器内编程时使用 Docker 内网 hostname：

```java
// HDFS
String hdfsPath = "hdfs://hadoop-namenode:9000/";

// Kafka
String brokers = "kafka:9092";

// Redis
Jedis jedis = new Jedis("redis", 6379);
jedis.auth("Admin@123");

// MySQL
String url = "jdbc:mysql://mysql:3306/spark_db";
String user = "spark";
String password = "Admin@123";
```

## 自定义配置

编辑 `.env` 文件可修改 IP、端口、密码等，无需重建镜像：

```ini
SUBNET=192.168.100.0/24
MYSQL_ROOT_PASSWORD=Admin@123
REDIS_PASSWORD=Admin@123
# ...
```

## 环境要求

- Docker Desktop 4.x+
- 国内用户需配置镜像加速器（Settings → Docker Engine）

```json
{
  "registry-mirrors": [
    "https://docker.m.daocloud.io",
    "https://dockerproxy.com"
  ]
}
```
