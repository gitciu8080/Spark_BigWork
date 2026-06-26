---
name: docker-bigdata-cluster
description: 基于 ubuntu:20.04 搭建多组件大数据 Docker 集群（Hadoop/ZooKeeper/Kafka/Spark）的完整方法，含静态 IP 编排、外置 .env 配置、config 分组、SSH 互信、entrypoint 角色切换等模式。
source: auto-skill
extracted_at: '2026-06-22T12:41:49.602Z'
---

# Docker 大数据集群搭建模式

## 适用场景

需要在单机 Docker 环境中搭建包含 Hadoop（多节点）、ZooKeeper（ensemble）、Kafka、Spark 等组件的完整大数据实训/开发集群。

## 整体架构

```
项目根/
├── .env                    # 所有 IP、端口、密码
├── docker-compose.yml      # 统一编排，自定义 bridge 网络 + 静态 IP
├── <组件>/Dockerfile       # 每个组件独立镜像
├── <组件>/entrypoint.sh    # 运行时根据角色启动对应服务
├── config/<组件>/          # 配置文件分组，运行时挂载进容器
├── HDFS/                   # HDFS 数据独立目录
└── data/<组件>/            # 其他组件持久化数据
```

## 关键模式

### 1. Dockerfile 模式（ubuntu:20.04）

```dockerfile
FROM ubuntu:20.04
ENV COMPONENT_HOME=/opt/<component>  JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64
RUN apt-get update && apt-get install -y openjdk-8-jdk wget curl net-tools
RUN wget -q <archive-url> -O /tmp/pkg.tar.gz && tar -xzf /tmp/pkg.tar.gz -C /opt/ && mv ...
COPY entrypoint.sh /entrypoint.sh
CMD ["/entrypoint.sh"]
```

**Why:** 统一基础镜像确保版本兼容性，比混合使用官方镜像减少 JDK/glibc 不一致问题。Hadoop/ZK/Kafka 生态普遍对 JDK 8 兼容最好。

### 2. Hadoop 多节点 SSH 互信模式

同一镜像在 build 时生成 RSA 密钥对并写入 `~/.ssh/authorized_keys`，配合：
```bash
echo "StrictHostKeyChecking no" >> /etc/ssh/ssh_config
echo "UserKnownHostsFile /dev/null" >> /etc/ssh/ssh_config
```

**Why:** 所有容器用同一镜像 → 密钥相同 → 出 NAT 网络下自动互信，无需运行时额外交换密钥。禁用 known_hosts 避免 IP 重复检查。

### 3. Entrypoint 角色切换模式

通过 docker-compose `environment: SERVICE_ROLE=namenode|datanode` 区分行为：
```bash
if [ "${SERVICE_ROLE}" = "namenode" ]; then
    # 等待 DataNode SSH 就绪 → 格式化（仅首次）→ 启动 NameNode + ResourceManager
elif [ "${SERVICE_ROLE}" = "datanode" ]; then
    # 等待 NameNode SSH 就绪 → 启动 DataNode + NodeManager
fi
tail -f /dev/null  # 保持容器存活
```

**Why:** 一个 Dockerfile + 一个 entrypoint 覆盖多角色，减少重复代码。`tail -f /dev/null` 是比 `sleep infinity` 更兼容的方式。

### 4. 配置文件外挂模式

所有组件配置放 `config/<组件>/`，docker-compose 中通过 `volumes` 逐文件挂载：
```yaml
volumes:
  - ./config/hadoop/core-site.xml:/opt/hadoop/etc/hadoop/core-site.xml
  - ./config/hadoop/hdfs-site.xml:/opt/hadoop/etc/hadoop/hdfs-site.xml
```

**Why:** 修改配置无需重建镜像，只需 `docker-compose restart`。按组件分组便于维护。

### 5. Spark on YARN 集成模式

Spark 容器需要同时安装 Hadoop 客户端（用于 `hadoop classpath` 和 `hdfs` 命令）：
- Spark 镜像中也安装 Hadoop（同版本）
- `HADOOP_CONF_DIR` 指向挂载的 Hadoop 配置目录
- `SPARK_DIST_CLASSPATH=$(hadoop classpath)` 确保 Spark 能找到 YARN 集群的 jar

**Why:** 仅靠 Spark 自带 hadoop-client jar 不够，`hadoop classpath` 需要完整的 Hadoop 安装。

### 6. .env 外置变量模式

```ini
# .env
SUBNET=192.168.100.0/24
HADOOP_NAMENODE_IP=192.168.100.10
MYSQL_ROOT_PASSWORD=Admin@123
```

docker-compose.yml 通过 `${VAR}` 引用，`ipv4_address: ${HADOOP_NAMENODE_IP}`。

**Why:** 同一份 compose 文件可适配不同环境（测试/生产），敏感信息不写进 compose 文件，方便团队协作时 .gitignore。

## 常用版本兼容矩阵

| Hadoop | ZooKeeper | Kafka  | Spark  | JDK |
|--------|-----------|--------|--------|-----|
| 3.3.6  | 3.8.4     | 2.4.1  | 3.3.0  | 8   |
| 3.2.4  | 3.7.1     | 2.13-3.6 | 3.4.x | 8/11 |

## 常见故障排查

### ⚠️ 中文目录名导致 "project name must not be empty"

Docker Compose 默认用所在目录名作为 project name。如果项目路径含中文（如 `实训/`），无法提取合法名称。

**解决：** 在 `.env` 中添加：
```ini
COMPOSE_PROJECT_NAME=bigdata
```

### ⚠️ sed -i 在 Windows 挂载卷上报 "Device or resource busy"

Windows 目录通过 bind mount 进入容器后，`sed -i`（原地编辑）会在同目录创建临时文件，与 Windows 文件系统驱动冲突。

**解决：** 用 `/tmp` 中转：
```bash
sed "s|old|new|" /mounted/config.file > /tmp/config.tmp
cat /tmp/config.tmp > /mounted/config.file
rm -f /tmp/config.tmp
```

### ⚠️ Docker Hub 直连失败（国内网络）

`docker pull` / `docker build` 拉取 `ubuntu:20.04` 等基础镜像超时。

**解决：** Docker Desktop → Settings → Docker Engine 添加：
```json
"registry-mirrors": [
  "https://docker.m.daocloud.io",
  "https://dockerproxy.com"
]
```

## 验证方法

1. `docker-compose up -d` 启动全部容器
2. 访问 `http://localhost:9870` 验证 HDFS（应看到 2 个 DataNode）
3. 访问 `http://localhost:8088` 验证 YARN
4. `docker exec spark-client spark-submit --master yarn --deploy-mode cluster --class org.apache.spark.examples.SparkPi /opt/spark/examples/jars/spark-examples_2.12-3.3.0.jar 10` 验证 Spark on YARN
