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

FROM amazoncorretto:25@sha256:84b86f379f8e04caf7b1ddc5326411f5eac161dbcdd2b547de7023902be7f5a5
LABEL org.opencontainers.image.authors="m.buechner@dnb.de"
ENV TZ=Europe/Berlin
# CVE-2026-141596: remove when Corretto ships the fixed Amazon Linux RPM.
RUN set -eu; \
    if [ "$(rpm -q expat)" = expat-2.11.0-1.amzn2023.0.1.x86_64 ]; then \
        sha=ade1a756ba49def2206a255474d03de82d947e431af79e3490df3cd48db62d74; \
        curl -fsSL --retry 3 -o /tmp/expat.rpm \
            "https://cdn.amazonlinux.com/al2023/blobstore/$sha/expat-2.11.0-1.amzn2023.0.2.x86_64.rpm"; \
        echo "$sha  /tmp/expat.rpm" | sha256sum -c -; \
        rpmkeys --checksig /tmp/expat.rpm; \
        rpm -U /tmp/expat.rpm; \
        rm /tmp/expat.rpm; \
    fi
WORKDIR /opt/iiif
COPY --from=build /workspace/target/iiif.jar /workspace/target/bom.json ./
# Embedded Tomcat needs a writable temporary directory on a read-only root.
VOLUME ["/tmp"]
USER 10001:10001
EXPOSE 8080
CMD ["java", "-jar", "iiif.jar"]
