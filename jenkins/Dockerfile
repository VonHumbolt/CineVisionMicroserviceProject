# Jenkins plus the tools our pipeline needs.
# The tools are copied from their official images, with pinned versions.
FROM jenkins/jenkins:2.580.3-lts-jdk21

# Docker command line: builds and pushes images through the laptop's Docker
COPY --from=docker:29.10.2-cli /usr/local/bin/docker /usr/local/bin/docker
COPY --from=docker:29.10.2-cli /usr/local/libexec/docker/cli-plugins/docker-buildx /usr/local/libexec/docker/cli-plugins/docker-buildx
COPY --from=docker:29.10.2-cli /usr/local/libexec/docker/cli-plugins/docker-compose /usr/local/libexec/docker/cli-plugins/docker-compose

# kubectl: deploys to the k3s cluster (same version as the cluster)
COPY --from=registry.k8s.io/kubectl:v1.37.4 /bin/kubectl /usr/local/bin/kubectl

COPY plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt
