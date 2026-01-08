# GCP Bootstrap

Set up Google Cloud Platform infrastructure for development and deployment.

## Owner
DevOps Agent

## Priority
P0

## Acceptance Criteria
- [ ] `pnpm deploy:dev` works in one command
- [ ] All 4 Cloud Run services are created
- [ ] Firestore database is provisioned
- [ ] CI pipeline runs on every push
- [ ] Secrets are managed in Secret Manager
- [ ] Artifact Registry stores Docker images

## Completed
- [x] (empty initially)

## Current Work
- [ ] Create Cloud Run service placeholders
  - Service 1: match-processor (event processing service)
  - Service 2: web-api (REST API for web app)
  - Service 3: web-app (Next.js frontend)
  - Service 4: score-ingestion (provider polling service)
  - Configure minimal container images for each
  - Set up service-to-service authentication

- [ ] Set up Firestore database
  - Create Firestore database in native mode
  - Configure indexes for common queries
  - Set up security rules for development
  - Create collections: matches, events, snapshots

- [ ] Configure CI pipeline
  - Choose between Cloud Build or GitHub Actions
  - Set up build triggers on main branch
  - Configure Docker image builds
  - Set up automated testing stage
  - Configure deployment to dev environment

- [ ] Set up Secret Manager for secrets
  - Create secrets for API keys
  - Create secrets for service account keys
  - Configure Cloud Run services to access secrets
  - Document secret naming conventions

- [ ] Create deploy-dev script
  - Write pnpm script that deploys all services
  - Include environment variable configuration
  - Add health check verification
  - Include rollback instructions
  - Test full deployment from scratch

- [ ] Set up Artifact Registry for images
  - Create Docker repository
  - Configure authentication
  - Set up image retention policies
  - Tag images with git commit SHA

## Next Steps
- [ ] Set up production environment
- [ ] Configure monitoring and alerting
- [ ] Set up Cloud Logging
- [ ] Create runbook for common operations
- [ ] Set up staging environment
