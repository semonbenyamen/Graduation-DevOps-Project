# Docker Documentation

## 1. Overview

Docker is used to containerize the Track System frontend and backend applications.

The project contains two production-oriented Docker images:

```text
track-system-frontend
track-system-backend
```

The frontend uses a multi-stage Docker build, while the backend uses a lightweight Node.js Alpine runtime.

Docker was also used to validate the complete application locally before preparing the AWS EKS deployment.

---

# 2. Docker Architecture

Local container architecture:

```text
Browser
   |
   | HTTP :8080
   v
Frontend Container
React + Nginx
   |
   | /api
   v
Backend Container
Node.js / Express
   |
   | TCP 5432
   v
PostgreSQL Container
```

All containers communicate through a dedicated Docker network:

```text
track-system-network
```

---

# 3. Docker Directory Structure

Relevant files:

```text
.
├── frontend/
│   ├── Dockerfile
│   ├── .dockerignore
│   ├── nginx.conf
│   ├── package.json
│   └── package-lock.json
│
└── backend/
    ├── Dockerfile
    ├── .dockerignore
    ├── package.json
    └── package-lock.json
```

---

# 4. Frontend Docker Image

The frontend application is built using a multi-stage Dockerfile.

File:

```text
frontend/Dockerfile
```

Dockerfile:

```dockerfile
# ---------- Stage 1: Build the React application ----------
FROM node:20-alpine AS build

WORKDIR /app

COPY package*.json ./

RUN npm ci

COPY . .

RUN npm run build


# ---------- Stage 2: Serve the application with Nginx ----------
FROM nginx:alpine

COPY --from=build /app/dist /usr/share/nginx/html

COPY nginx.conf /etc/nginx/conf.d/default.conf

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
```

---

# 5. Why Multi-Stage Build Is Used

The frontend container uses two stages.

## Stage 1 - Build

```text
node:20-alpine
```

is used to:

1. Install npm dependencies.
2. Copy the React source code.
3. Execute the Vite production build.
4. Generate the final static application under:

```text
dist/
```

---

## Stage 2 - Runtime

The second stage uses:

```text
nginx:alpine
```

Only the production static files are copied from the first stage.

The Node.js build environment is therefore not required inside the final frontend runtime image.

Conceptually:

```text
React Source
     |
     v
Node.js Build Container
     |
     | npm run build
     v
dist/
     |
     v
Nginx Runtime Container
```

This provides a smaller and cleaner production runtime image.

---

# 6. Frontend Nginx Configuration

File:

```text
frontend/nginx.conf
```

The Nginx configuration supports both the React Single Page Application and backend API routing.

Relevant configuration:

```nginx
location / {
    root /usr/share/nginx/html;
    index index.html index.htm;
    try_files $uri $uri/ /index.html;
}

location /api {
    proxy_pass http://backend:8000;
}
```

---

# 7. React SPA Routing

The following directive:

```nginx
try_files $uri $uri/ /index.html;
```

allows frontend client-side routes to fall back to:

```text
index.html
```

instead of returning an Nginx 404 response.

---

# 8. Backend Proxy

Requests beginning with:

```text
/api
```

are forwarded to:

```text
http://backend:8000
```

The name:

```text
backend
```

is resolved through the container or Kubernetes service network depending on the environment.

Local Docker flow:

```text
Browser
   |
   v
Nginx
   |
   | /api
   v
backend:8000
```

---

# 9. Frontend Docker Ignore File

File:

```text
frontend/.dockerignore
```

Configuration:

```text
node_modules
dist
npm-debug.log*
.env
.git
.gitignore
Dockerfile*
README.md
```

This prevents unnecessary local files from being sent to the Docker build context.

Important excluded directories include:

```text
node_modules
dist
.git
```

Environment files are also excluded.

---

# 10. Frontend Image Build

The frontend image was built using:

```bash
docker build -t track-system-frontend:local ./frontend
```

The build completed successfully.

The Vite production build was also independently validated using:

```bash
cd frontend
npm ci
npm run build
```

Result:

```text
vite building client environment for production...
31 modules transformed
built successfully
```

---

# 11. Frontend Runtime Port

The frontend container exposes:

```text
80
```

For local testing, it was mapped to:

```text
localhost:8080
```

using:

```bash
docker run -d \
  --name frontend \
  --network track-system-network \
  -p 8080:80 \
  track-system-frontend:local
```

The application could then be accessed from:

```text
http://localhost:8080
```

---

# 12. Backend Docker Image

The backend Dockerfile is located at:

```text
backend/Dockerfile
```

Configuration:

```dockerfile
# Use Node.js 20 on Alpine Linux to keep the backend image lightweight.
FROM node:20-alpine

# Set the working directory inside the container.
WORKDIR /app

# Copy dependency files first so Docker can reuse the dependency layer
# when the application source code changes.
COPY package*.json ./

# Install only production dependencies using package-lock.json
# to create a reproducible production build.
RUN npm ci --omit=dev

# Copy the backend source code and assign ownership to the
# built-in non-root Node.js user.
COPY --chown=node:node . .

# Run the application as a non-root user for better container security.
USER node

# The Express backend listens on port 8000.
EXPOSE 8000

# Start the backend application when the container starts.
CMD ["npm", "start"]
```

---

# 13. Lightweight Runtime

The backend uses:

```text
node:20-alpine
```

Alpine provides a lightweight Linux base image suitable for application containers.

Production-only dependencies are installed using:

```bash
npm ci --omit=dev
```

Development dependencies are therefore not intentionally included in the production backend runtime.

---

# 14. Docker Layer Caching

The backend copies:

```text
package.json
package-lock.json
```

before copying the application source code.

Sequence:

```text
COPY package*.json
      |
      v
npm ci --omit=dev
      |
      v
COPY application source
```

This allows Docker to reuse the dependency layer when application code changes but dependency definitions remain unchanged.

The frontend Dockerfile follows the same general dependency-layer strategy.

---

# 15. Non-Root Backend Container

The backend image runs the application using:

```dockerfile
USER node
```

The Node.js image provides this built-in non-root account.

Application files are copied using:

```dockerfile
COPY --chown=node:node . .
```

This avoids running the application process as the root user inside the container.

---

# 16. Backend Docker Ignore File

File:

```text
backend/.dockerignore
```

Configuration:

```text
node_modules
npm-debug.log*
.env
.git
.gitignore
Dockerfile*
README.md
coverage
```

This keeps local dependencies, Git metadata, environment files, and development artifacts outside the image build context.

---

# 17. Backend Image Build

The backend image was built using:

```bash
docker build -t track-system-backend:local ./backend
```

The Docker build completed successfully.

---

# 18. Package Lock Issue Encountered

During the initial backend Docker build, the command:

```bash
npm ci --omit=dev
```

identified that:

```text
package.json
```

and:

```text
package-lock.json
```

were not synchronized.

Because `npm ci` requires dependency definitions and the lock file to be consistent, the dependency lock file was updated locally using:

```bash
cd backend
npm install
```

After synchronizing the dependency files, the backend Docker image was rebuilt successfully.

This change preserved the use of:

```bash
npm ci --omit=dev
```

inside the production Dockerfile.

---

# 19. Dependency Audit Results

Local npm installation reported dependency security findings in the existing application dependencies.

Frontend audit:

```text
7 vulnerabilities
1 low
6 high
```

Backend audit:

```text
9 vulnerabilities
1 low
4 moderate
4 high
```

These audit findings did not prevent the application build or syntax validation.

A forced dependency upgrade such as:

```bash
npm audit fix --force
```

was intentionally not applied during the DevOps packaging work because forced dependency changes may introduce application-breaking version upgrades.

Dependency remediation should be handled through controlled application dependency testing.

---

# 20. Backend Runtime Port

The backend exposes:

```text
8000
```

through:

```dockerfile
EXPOSE 8000
```

Local mapping:

```text
localhost:8000
        ↓
container:8000
```

---

# 21. Docker Network

A dedicated Docker network was created:

```bash
docker network create track-system-network
```

Network name:

```text
track-system-network
```

This provides container-name DNS resolution between the application containers.

Example:

```text
backend
postgres-db
frontend
```

can communicate through the Docker network without using host IP addresses.

---

# 22. Local PostgreSQL Container

Amazon RDS is the target production database.

For local Docker validation only, a PostgreSQL container was used.

Command:

```bash
docker run -d \
  --name postgres-db \
  --network track-system-network \
  -e POSTGRES_DB=LeaveTrackDB \
  -e POSTGRES_USER=postgres \
  -e POSTGRES_PASSWORD=password \
  postgres:15-alpine
```

This local password is strictly a development/test value.

It is not the production AWS database credential.

---

# 23. PostgreSQL Local Configuration

Local database settings:

```text
Database: LeaveTrackDB
Username: postgres
Port:     5432
```

Container DNS hostname:

```text
postgres-db
```

The PostgreSQL logs confirmed:

```text
database system is ready to accept connections
```

before the backend application was started.

---

# 24. Local Backend Container

The backend was started using:

```bash
docker run -d \
  --name backend \
  --network track-system-network \
  -p 8000:8000 \
  -e DB_HOST=postgres-db \
  -e DB_PORT=5432 \
  -e DB_NAME=LeaveTrackDB \
  -e DB_USER=postgres \
  -e DB_PASSWORD=password \
  -e JWT_SECRET=local-dev-jwt-secret \
  track-system-backend:local
```

The environment configuration connects the backend to the local PostgreSQL container.

---

# 25. Backend Environment Variables

The backend uses environment variables including:

```text
DB_HOST
DB_PORT
DB_NAME
DB_USER
DB_PASSWORD
JWT_SECRET
```

Production values are not intended to be hardcoded inside the Docker image.

In the target AWS architecture:

```text
DB_HOST
```

points to Amazon RDS.

Sensitive credentials are sourced through AWS Secrets Manager.

---

# 26. Local Frontend Container

The frontend was started using:

```bash
docker run -d \
  --name frontend \
  --network track-system-network \
  -p 8080:80 \
  track-system-frontend:local
```

Local URL:

```text
http://localhost:8080
```

---

# 27. Running Container Validation

The following containers were successfully run together:

```text
frontend
backend
postgres-db
```

The runtime architecture was:

```text
localhost:8080
      |
      v
Frontend / Nginx
      |
      v
Backend :8000
      |
      v
PostgreSQL :5432
```

---

# 28. Backend Health Validation

The backend provides:

```text
/health
```

The endpoint was successfully accessed during local testing.

This endpoint is later reused by Kubernetes readiness and liveness probes.

---

# 29. Prometheus Metrics Validation

The backend also provides:

```text
/metrics
```

The endpoint was successfully available locally.

This endpoint is later scraped by Prometheus in the target Kubernetes environment.

Target Prometheus configuration:

```text
backend.track-system.svc.cluster.local:8000/metrics
```

---

# 30. End-to-End Application Validation

The local Docker deployment was tested through the frontend application.

Successful application operations included:

```text
User Registration
User Login
Profile Retrieval
Leave Data Retrieval
```

Backend logs showed successful HTTP operations such as:

```text
POST /register - 201
POST /login - 200
GET /profile - 200
GET /my-leaves - 200
```

This demonstrated that the following complete flow worked locally:

```text
React
  ↓
Nginx
  ↓
Express Backend
  ↓
PostgreSQL
```

---

# 31. Local Docker Images

After the builds, Docker contained both application images:

```text
track-system-backend:local
track-system-frontend:local
```

This provided local evidence that both Dockerfiles successfully produced application images.

---

# 32. Production Container Registry

Local tags are used only during development.

The target AWS architecture uses Amazon ECR repositories:

```text
track-system-backend
track-system-frontend
```

The application CI/CD pipeline tags production images using the Git commit SHA.

Example:

```text
track-system-backend:a1b2c3...
track-system-frontend:a1b2c3...
```

---

# 33. CI Docker Build

The GitHub Actions application pipeline independently builds both Docker images.

Workflow:

```text
.github/workflows/app-deploy.yml
```

CI flow:

```text
Checkout
   ↓
Application Validation
   ↓
Docker Backend Build
   ↓
Docker Frontend Build
```

This Docker build stage successfully ran in GitHub Actions without requiring an AWS account.

---

# 34. AWS Deployment Stage

The production pipeline is designed to continue with:

```text
Docker Build
     ↓
AWS Authentication
     ↓
Amazon ECR Login
     ↓
Docker Push
     ↓
Amazon EKS
```

In the current validation environment, AWS-dependent deployment is intentionally skipped because no authorized AWS account is connected.

This does not affect the locally verified Docker build process.

---

# 35. Docker and Kubernetes Relationship

Docker creates the application images.

Helm/Kubernetes consumes these images.

Conceptually:

```text
Source Code
    ↓
Dockerfile
    ↓
Docker Image
    ↓
Amazon ECR
    ↓
Helm values
    ↓
EKS Deployment
    ↓
Kubernetes Pods
```

---

# 36. Local vs Production Database

It is important to distinguish the environments.

## Local Validation

```text
Docker PostgreSQL Container
```

was used only to verify the application locally.

## Target Production

```text
Amazon RDS PostgreSQL
```

is used by the AWS architecture.

The PostgreSQL Docker container is therefore not part of the production Kubernetes design.

---

# 37. Security Considerations

The Docker implementation includes several security considerations:

- Backend runs as a non-root user.
- `.env` files are excluded from build contexts.
- Production backend dependencies are installed without development dependencies.
- Production credentials are not embedded in Dockerfiles.
- Secrets are supplied at runtime.
- Nginx is used as the frontend production server.
- Local development passwords are not used as production AWS credentials.

---

# 38. Docker Validation Commands

Useful validation commands:

```bash
docker images
```

Check containers:

```bash
docker ps
```

View backend logs:

```bash
docker logs backend
```

View PostgreSQL logs:

```bash
docker logs postgres-db
```

Test backend:

```text
http://localhost:8000/health
```

Test metrics:

```text
http://localhost:8000/metrics
```

Test frontend:

```text
http://localhost:8080
```

---

# 39. Cleanup

Local containers can be stopped using:

```bash
docker stop frontend backend postgres-db
```

Remove containers:

```bash
docker rm frontend backend postgres-db
```

Remove the local test network:

```bash
docker network rm track-system-network
```

Local application images can be removed when no longer required:

```bash
docker rmi track-system-frontend:local
docker rmi track-system-backend:local
```

---

# 40. Validation Summary

The following Docker activities were completed successfully:

| Validation | Result |
|---|---|
| Backend Docker build | PASS |
| Frontend Docker build | PASS |
| Docker network creation | PASS |
| Local PostgreSQL startup | PASS |
| Backend container startup | PASS |
| Frontend container startup | PASS |
| Backend `/health` | PASS |
| Backend `/metrics` | PASS |
| Frontend browser access | PASS |
| Registration flow | PASS |
| Login flow | PASS |
| Backend-to-database connection | PASS |
| GitHub Actions Docker build | PASS |

---

# 41. Summary

Docker provides the application packaging layer of the Track System deployment.

The frontend uses:

```text
React Build
    ↓
Nginx Runtime
```

The backend uses:

```text
Node.js Alpine
    ↓
Production Dependencies
    ↓
Non-root Runtime
```

Both images were built and tested locally as part of a complete application stack before preparing them for Amazon ECR and Amazon EKS deployment.