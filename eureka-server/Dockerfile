# Build from the repository root, because the parent pom.xml is there:
#   docker build -f eureka-server/Dockerfile -t cinevision-eureka-server .

# Stage 1: build the JAR with Maven and JDK 17
FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /src
COPY pom.xml .
COPY eureka-server eureka-server
# The cache mount keeps downloaded libraries between builds
RUN --mount=type=cache,target=/root/.m2 \
    mvn -B -ntp -f eureka-server/pom.xml package

# Stage 2: small image with only the Java runtime and the JAR
FROM eclipse-temurin:17-jre-alpine
WORKDIR /app
COPY --from=build /src/eureka-server/target/eureka-server-*.jar app.jar
# Let Java use up to 75% of the container's memory limit (the default is 25%)
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75"
# Do not run as root. A numeric ID lets Kubernetes verify it.
USER 10001
EXPOSE 8761
ENTRYPOINT ["java", "-jar", "app.jar"]
