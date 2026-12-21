# syntax=docker/dockerfile:1
FROM maven:3-amazoncorretto-25@sha256:e2d94dc62db4617a16bef9253221b275b4d80666ec631562ead0e6ef9f7f9aed AS build
ARG SOURCE_DATE_EPOCH
WORKDIR /workspace
COPY .mvn/ .mvn/
COPY --chmod=755 mvnw .
COPY pom.xml .
COPY src/ src/
# The base image's MAVEN_CONFIG directory would become a Maven CLI argument.
RUN --mount=type=cache,target=/root/.m2 \
    MAVEN_CONFIG= ./mvnw --batch-mode --no-transfer-progress \
    ${SOURCE_DATE_EPOCH:+"-Dproject.build.outputTimestamp=$SOURCE_DATE_EPOCH"} verify

FROM amazoncorretto:25@sha256:25edc8a361cc321cf897e4798ae408f0fe5f984a0d6bf7c2fd2a5417a1083f90
LABEL org.opencontainers.image.authors="m.buechner@dnb.de"
ENV TZ=Europe/Berlin
WORKDIR /opt/iiif
COPY --from=build /workspace/target/iiif.jar /workspace/target/bom.json ./
# Embedded Tomcat needs a writable temporary directory on a read-only root.
VOLUME ["/tmp"]
USER 10001:10001
EXPOSE 8080
CMD ["java", "-jar", "iiif.jar"]
