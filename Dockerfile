# Base images are pinned by digest; Dependabot proposes digest updates (see .github/dependabot.yml).
# The jar does not depend on the platform, so a multi-arch build runs Gradle once, natively.
FROM --platform=$BUILDPLATFORM eclipse-temurin:21-jdk@sha256:8ad118b146aa92da815b576441acd6b42b38236797ad0b6edc8c200b85bb0734 AS build
WORKDIR /src
COPY . .
RUN ./gradlew shadowJar --no-daemon

FROM eclipse-temurin:21-jre@sha256:d77e090ae1f6970c047b443c6f0a6c1358b0426d44432bb5a7753408cd43de0d
RUN useradd --uid 10001 --create-home --shell /usr/sbin/nologin fakellm
WORKDIR /app
COPY --from=build /src/build/libs/fake-llm-all.jar /app/fake-llm-all.jar
# The fakellm user, by UID, so the runtime user is unambiguous without reading /etc/passwd.
USER 10001
EXPOSE 8080
# GET /health answers 200 once the server listens. curl comes with the eclipse-temurin base.
# sh expands PORT, the port the server reads, at each probe; the --port flag is not visible here
# (see README, Install). Docker reads exit 1 as unhealthy and reserves 2, so curl's codes map to 1.
HEALTHCHECK --interval=5s --timeout=3s --start-period=30s --retries=3 \
  CMD ["sh", "-c", "curl -fsS -o /dev/null \"http://127.0.0.1:${PORT:-8080}/health\" || exit 1"]
# Exec form: arguments after the image name are appended, so
# `docker run fake-llm --scenario hello` reaches the process.
ENTRYPOINT ["java", "-jar", "/app/fake-llm-all.jar"]
