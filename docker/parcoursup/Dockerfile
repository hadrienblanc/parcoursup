FROM ubuntu:22.04

RUN apt-get update && apt-get upgrade -y

RUN apt-get install -y maven wget openjdk-17-jdk

# Configuration de JAVA_HOME pour supporter multi-architecture
RUN ARCH=$(dpkg --print-architecture) && \
    update-java-alternatives --set java-1.17.0-openjdk-${ARCH} && \
    echo "export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-${ARCH}" >> /etc/profile.d/java.sh && \
    ln -sf /usr/lib/jvm/java-17-openjdk-${ARCH} /usr/lib/jvm/java-17-openjdk

ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk
ENV PATH=$JAVA_HOME/bin:$PATH

WORKDIR /algorithmes-de-parcoursup/

ENV DOCKERIZE_VERSION v0.9.3
RUN wget https://github.com/jwilder/dockerize/releases/download/$DOCKERIZE_VERSION/dockerize-linux-amd64-$DOCKERIZE_VERSION.tar.gz \
    && tar -C /usr/local/bin -xzvf dockerize-linux-amd64-$DOCKERIZE_VERSION.tar.gz \
    && rm dockerize-linux-amd64-$DOCKERIZE_VERSION.tar.gz

COPY ./ /algorithmes-de-parcoursup/
#RUN mvn clean -P ordreAppel-executable compile assembly:single
