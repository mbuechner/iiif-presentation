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
The self-hosted Renovate CLI used the shared preset. Run `renovate mbuechner/iiif-presentation` with a configured GitHub runner for future updates. Branch protection requires `Maven verify` and `iiif / checks` on up-to-date PRs. Docker digest and patch updates and Maven patches qualify for auto-merge. Majors require manual review.

On `main`, the workflow publishes `iiif-<commit>` and builds the tagged source from `.` once per missing `candidate-<commit>` in
`ghcr.io/mbuechner/iiif-presentation/iiif`. At 06:17 UTC daily it checks the candidate again.
Syft must find Maven and OS packages in the CycloneDX inventory. Trivy blocks CRITICAL and fixable HIGH.
An anonymous pull, HTTP 200 on `GET /` at port 8080 and verified Cosign signatures for the image and SBOM precede `:verified`.
Check the run summary and `evidence-iiif-*` artifacts for the decision. A held candidate keeps the previous tag and one incident open.
Registry-only mode leaves OpenShift and `:rolling` untouched.

Run `gh workflow run iiif.yml` to reconcile the current release. The root build context also includes documentation commits.

### Delivery checks · 21 December 2026

| Change | GHCR manifest and result |
|---|---|
| [Initial run](https://github.com/mbuechner/iiif-presentation/actions/runs/50756556224) | `sha256:afe1ccbc8dc6785c7b7aece3168d2dc5d2299979521de63605f66a7c4d847d0a` held for 19 fixable HIGH findings. |
| [Renovate #7](https://github.com/mbuechner/iiif-presentation/pull/7) changed only the Corretto 25 digest | `sha256:89e34b8d4557959aa6c4a3215e8c14ca0f6bd7879f078a893bf906b2264bda50` — [one build](https://github.com/mbuechner/iiif-presentation/actions/runs/50757147758), [zero builds on rescan](https://github.com/mbuechner/iiif-presentation/actions/runs/50757372301). Both scans blocked CVE-2026-141596 and kept the same [incident #6](https://github.com/mbuechner/iiif-presentation/issues/6). |
| [RPM fix #9](https://github.com/mbuechner/iiif-presentation/pull/9) | `sha256:dd6daacdf1997b06a1f85e58410032abdf1de8259c8841686af3c18470256e41` [passed](https://github.com/mbuechner/iiif-presentation/actions/runs/50758368537) with signed Amazon Linux expat 2.11.0-1.amzn2023.0.2. Remove the conditional update once the base includes the fix. |
| [Renovate #8](https://github.com/mbuechner/iiif-presentation/pull/8) upgraded Spring Boot 4.2.0 → 4.2.1 | [Published Git release](https://github.com/mbuechner/iiif-presentation/releases/tag/iiif-29b621e0629a74125d73f7f86844f1e94c9ebee9) → [verified image](https://github.com/mbuechner/iiif-presentation/actions/runs/50758992622) below. CycloneDX contains 51 Maven and 144 RPM components. Trivy reported one MEDIUM finding in libXtst (CVE-2026-109088) and no blockers. |

```bash
digest=sha256:e9bf080d077659cfebd64f7e07231798e688f3fabd1ec184a0d6a8e11cc3600f
image="ghcr.io/mbuechner/iiif-presentation/iiif@$digest"
identity=(--certificate-identity https://github.com/mbuechner/digestwerk/.github/workflows/delivery.yml@56b281c21174a277294ab227e365f2c596605792
          --certificate-oidc-issuer https://token.actions.githubusercontent.com
          --certificate-github-workflow-repository mbuechner/iiif-presentation)
cosign verify "${identity[@]}" "$image" >/dev/null
cosign verify-attestation "${identity[@]}" --type cyclonedx "$image" >/dev/null
gh workflow run iiif.yml -f digest="$digest"    # scan only, no promotion
gh run download 50758992622 -n evidence-iiif-1 -D target/patch-evidence  # 30-day retention
```

[Local Podman drill](proof/rollback.json) with a loopback registry and an in-memory issue tracker. Three replays of the same Trivy finding produced one notification and left `rolling` unchanged. An injected readiness failure (HTTP 404) triggered rollback. The restored pod returned HTTP 200 on `/` and its `imageID` matched the manifest config. A retry skipped the withdrawn image. The local images used a temporary signing key and have different digests from GHCR. No approved namespace was available. OpenShift ImageStream import, deployment trigger, pod `imageID` and rollback remain untested.
