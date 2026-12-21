[![Java CI with Maven](https://github.com/mbuechner/iiif-presentation/actions/workflows/maven.yml/badge.svg)](https://github.com/mbuechner/iiif-presentation/actions/workflows/maven.yml) [![IIIF delivery](https://github.com/mbuechner/iiif-presentation/actions/workflows/iiif.yml/badge.svg)](https://github.com/mbuechner/iiif-presentation/actions/workflows/iiif.yml)

# IIIF

This service generates IIIF Presentation API 3.0 manifests from Deutsche Digitale Bibliothek (DDB) records.

## Local build and run

Install Amazon Corretto 25 LTS and use the Maven wrapper to build and run the tests.

```sh
./mvnw verify
```

On Windows, run `.\mvnw.cmd verify`. Start the service by running `java -jar target/iiif.jar` from the project root. The service uses the public DDB API v2 for production, Q1, and Q2.

The service listens on port 8080 by default. Set `IIIF_PORT` to change the port or `IIIF_PATH_PREFIX` to serve it under a path such as `/iiif`. When serving the application through a reverse proxy, set `IIIF_BASEURL` to the public origin used in generated manifests.

`IIIF_MAX_METADATA_BYTES` and `IIIF_MAX_MANIFEST_BYTES` set the maximum decoded source and generated manifest sizes in bytes. Each defaults to 64 MiB.

Set these options through environment variables or a local `.env` file. The file [`.env.example`](src/main/resources/.env.example) lists the settings. To load an existing `.env` under `src/main/resources`, set `SPRINGDOTENV_DIRECTORY=src/main/resources` in the environment.

## Docker

```sh
docker build --platform linux/amd64 --pull --tag iiif .
docker run --rm --publish 8080:8080 iiif
```

Use `--env-file .env` to pass optional settings to the container from a local file.

The container runs as UID and GID `10001` and listens on port `8080` by default.
Maven builds it in `maven:3-amazoncorretto-25`, and it runs on `amazoncorretto:25`.
An online Maven `verify` writes the CycloneDX SBOM to `target/bom.json`.

## Container releases

[Digestwerk](https://github.com/mbuechner/digestwerk/tree/56b281c21174a277294ab227e365f2c596605792) handles the single HTTP service.
Run Renovate with the shared preset. Require `Maven verify` and `iiif / checks` on PRs before allowing automatic Docker digest and patch or Maven patch merges. Review majors manually.

On `main`, the workflow publishes `iiif-<commit>` and builds the tagged source from `.` once per missing `candidate-<commit>` in
`ghcr.io/mbuechner/iiif-presentation/iiif`. At 06:17 UTC daily it checks the candidate again.
Syft must find Maven and OS packages in the CycloneDX inventory. Trivy blocks CRITICAL and fixable HIGH.
An anonymous pull, HTTP 200 on `GET /` at port 8080 and verified Cosign signatures for the image and SBOM precede `:verified`.
Check the run summary and `evidence-iiif-*` artifacts for the decision. A held candidate keeps the previous tag and one incident open.
Registry-only mode leaves OpenShift and `:rolling` untouched.

```sh
gh workflow run iiif.yml                         # reconcile the current release
gh workflow run iiif.yml -f digest=sha256:...    # inventory and scan only
```
