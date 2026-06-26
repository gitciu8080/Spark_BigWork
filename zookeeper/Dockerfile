FROM ubuntu:20.04

ENV ZK_VERSION=3.8.4
ENV ZK_HOME=/opt/zookeeper
ENV JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64
ENV PATH=$PATH:$ZK_HOME/bin

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    openjdk-8-jdk \
    wget \
    curl \
    net-tools \
    && rm -rf /var/lib/apt/lists/*

RUN wget -q https://archive.apache.org/dist/zookeeper/zookeeper-${ZK_VERSION}/apache-zookeeper-${ZK_VERSION}-bin.tar.gz -O /tmp/zk.tar.gz && \
    tar -xzf /tmp/zk.tar.gz -C /opt/ && \
    mv /opt/apache-zookeeper-${ZK_VERSION}-bin ${ZK_HOME} && \
    rm /tmp/zk.tar.gz && \
    mkdir -p /data/zookeeper

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

CMD ["/entrypoint.sh"]
