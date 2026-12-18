# Long shell commands

```sh
kubectl --context gke_example-project_europe-west1_cluster-one --namespace payments-backend rollout status deployment/payments-api-canary --timeout=600s
gh pr create --title "feat(deploy): add the canary stage to the payments pipeline with a manual gate" --body "Adds a canary stage and a manual gate before the full rollout to production."
```

```
$ curl -sS -X POST -H 'Content-Type: application/json' -d '{"service":"payments-api","stage":"canary","percent":10}' https://deploy.example.invalid/api/v1/rollouts/start
```

```bash
docker run --rm -it -v "$PWD:/work" -w /work -e LOG_LEVEL=debug -e REGION=europe-west1 example.invalid/tools/builder:2026.12.03 make release VERSION=1.2.3
```

```yaml
description: this yaml line is long on purpose so that it wraps in the pdf and must keep pre-wrap behaviour intact
```

```sh
gcloud iam service-accounts add-iam-policy-binding backend-monorepo-publish@ci-build-identities.iam.gserviceaccount.com --member="serviceAccount:backend-monorepo-publish@ci-build-identities.iam.gserviceaccount.com" --role=roles/iam.serviceAccountTokenCreator
curl -sS https://artifactregistry.googleapis.com/v1/projects/ci-build/locations/eu/repositories/backend-releases
```
