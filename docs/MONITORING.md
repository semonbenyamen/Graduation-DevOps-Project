# Monitoring and Observability Documentation

## 1. Overview

The Track System project uses:

```text
Prometheus
+
Grafana
```

as the monitoring and observability stack.

The monitoring solution is designed to run on the same Amazon EKS cluster as the application while remaining logically separated inside a dedicated Kubernetes namespace.

Monitoring namespace:

```text
monitoring
```

The solution provides visibility into:

- Application availability
- Backend health
- CPU usage
- Memory usage
- Application metrics
- Kubernetes storage metrics
- Grafana dashboard visualization

---

# 2. Monitoring Architecture

The target monitoring flow is:

```text
Track System Backend
       |
       | /metrics
       v
Prometheus
       |
       | PromQL
       v
Grafana
       |
       v
Track System Application
Monitoring Dashboard
```

Prometheus collects metrics.

Grafana queries Prometheus and displays those metrics in dashboard panels.

---

# 3. Monitoring Directory Structure

Monitoring-specific configuration is stored under:

```text
monitoring/
```

Structure:

```text
monitoring/
├── prometheus-values.yaml
└── grafana-values.yaml
```

The project also contains the Helm charts:

```text
prometheus/
grafana/
```

The supplied dashboard is located in the repository root:

```text
grafana_dashboard.json
```

---

# 4. Kubernetes Namespace

Both Prometheus and Grafana are designed to run inside:

```text
monitoring
```

namespace.

This logically separates monitoring components from application workloads.

Application namespace:

```text
track-system
```

Monitoring namespace:

```text
monitoring
```

Conceptually:

```text
Amazon EKS
│
├── namespace: track-system
│   ├── Frontend Pods
│   └── Backend Pods
│
└── namespace: monitoring
    ├── Prometheus
    └── Grafana
```

---

# 5. Backend Metrics Endpoint

The Node.js backend exposes Prometheus-compatible metrics at:

```text
/metrics
```

Local endpoint:

```text
http://localhost:8000/metrics
```

This endpoint was successfully validated during the local Docker testing stage.

In Kubernetes, Prometheus accesses the backend through the internal Kubernetes Service.

---

# 6. Backend Kubernetes Service

Backend Service name:

```text
backend
```

Application namespace:

```text
track-system
```

Backend port:

```text
8000
```

Complete internal Kubernetes DNS address:

```text
backend.track-system.svc.cluster.local
```

Prometheus target:

```text
backend.track-system.svc.cluster.local:8000
```

Metrics URL:

```text
http://backend.track-system.svc.cluster.local:8000/metrics
```

---

# 7. Prometheus Configuration

Prometheus custom values are located at:

```text
monitoring/prometheus-values.yaml
```

The configuration prepares Prometheus for the Track System backend.

---

# 8. Prometheus Namespace

The monitoring configuration specifies:

```yaml
forceNamespace: "monitoring"
```

This ensures the Prometheus resources are associated with the monitoring namespace when deployed.

---

# 9. Prometheus Server

The Prometheus server uses the predictable name:

```text
track-system-prometheus
```

This makes internal service discovery easier for Grafana.

Conceptually:

```text
Grafana
   |
   v
track-system-prometheus
   |
   v
Prometheus
```

---

# 10. Prometheus Service

The Prometheus Service is configured as:

```text
ClusterIP
```

This means Prometheus does not need to be directly exposed to the public internet for Grafana to query it.

The traffic remains internal to Kubernetes.

---

# 11. Prometheus Persistence

For the current validation configuration:

```yaml
persistence:
  enabled: false
```

This simplifies local Helm validation.

A long-running production environment may enable persistent storage according to retention and operational requirements.

---

# 12. Prometheus Retention

Configured metric retention:

```text
7d
```

This represents a lightweight development-oriented retention setting.

Production retention should be selected based on:

- Storage capacity
- Compliance requirements
- Monitoring history requirements
- Cost

---

# 13. Prometheus Scrape Job

The backend scrape job is intentionally named:

```text
track-system
```

Configuration:

```yaml
job_name: "track-system"
```

This name is important because the supplied Grafana dashboard contains the health query:

```promql
up{job="track-system"}
```

---

# 14. Metrics Path

Prometheus retrieves metrics from:

```text
/metrics
```

Configuration:

```yaml
metrics_path: /metrics
```

---

# 15. Scrape Interval

Configured scrape interval:

```text
15s
```

Prometheus therefore attempts to retrieve the backend metrics every 15 seconds in the target environment.

---

# 16. Scrape Timeout

Configured scrape timeout:

```text
10s
```

If the target does not respond before this timeout, that scrape attempt may fail.

---

# 17. Prometheus Static Target

The Track System target is configured as:

```text
backend.track-system.svc.cluster.local:8000
```

Conceptually:

```text
Prometheus
    |
    | every 15 seconds
    v
Backend Service :8000
    |
    v
/metrics
```

---

# 18. Prometheus Target Validation

The Prometheus Helm chart was rendered locally.

The generated manifest contained:

```text
backend.track-system.svc.cluster.local:8000
```

This confirmed that the custom backend target was successfully included in the rendered Prometheus configuration.

---

# 19. Prometheus Job Validation

The rendered Prometheus manifest also contained:

```text
job_name: track-system
```

This confirmed that the scrape job required by the Grafana health query was included in the rendered configuration.

---

# 20. Kubernetes Metrics Components

The Prometheus configuration enables:

```text
kube-state-metrics
```

This provides Kubernetes object-state metrics used by some dashboard queries.

It also enables:

```text
prometheus-node-exporter
```

for node-level metrics.

---

# 21. Alertmanager

Alertmanager is disabled in the current project configuration.

```yaml
alertmanager:
  enabled: false
```

The graduation project focuses on application monitoring and dashboard visualization rather than alert-routing configuration.

Alertmanager could be added later for:

```text
Email alerts
Slack alerts
Pager notifications
Incident routing
```

---

# 22. Pushgateway

Prometheus Pushgateway is also disabled.

```yaml
prometheus-pushgateway:
  enabled: false
```

The Track System backend is a continuously running service that provides a normal Prometheus scrape endpoint.

Therefore Pushgateway is not required for this application monitoring design.

---

# 23. Backend Prometheus Annotations

The backend Kubernetes Deployment also includes annotations such as:

```yaml
prometheus.io/scrape: "true"
prometheus.io/path: "/metrics"
prometheus.io/port: "8000"
```

These document that the application is intended to expose Prometheus metrics.

The project additionally uses an explicit Track System scrape configuration.

---

# 24. Grafana Configuration

Grafana custom values are located at:

```text
monitoring/grafana-values.yaml
```

Grafana is configured as the visualization layer for Prometheus metrics.

---

# 25. Grafana Namespace

Grafana is also configured for:

```text
monitoring
```

namespace.

This places both monitoring tools together.

---

# 26. Grafana Service

Grafana Service type:

```text
ClusterIP
```

Service port:

```text
80
```

Grafana application target port:

```text
3000
```

---

# 27. Grafana Administration

Admin user:

```text
admin
```

A production password is not hardcoded inside the Git repository.

The Helm chart manages the administrator credential using Kubernetes Secret functionality.

This prevents committing a plain-text Grafana password to source control.

---

# 28. Grafana Signup

User self-registration is disabled.

Configuration:

```text
allow_sign_up = false
```

This reduces unnecessary public account creation in the target dashboard environment.

---

# 29. Prometheus Data Source

Grafana automatically provisions Prometheus as a datasource.

Datasource name:

```text
Prometheus
```

Type:

```text
prometheus
```

It is configured as the default Grafana datasource.

---

# 30. Prometheus Internal URL

Grafana connects to:

```text
http://track-system-prometheus.monitoring.svc.cluster.local
```

This communication remains inside the Kubernetes cluster.

Conceptually:

```text
Grafana Pod
     |
     | Kubernetes DNS
     v
track-system-prometheus.monitoring.svc.cluster.local
     |
     v
Prometheus Service
```

---

# 31. Grafana Datasource Validation

The Grafana chart was rendered locally using Helm.

The rendered manifests contained:

```text
http://track-system-prometheus.monitoring.svc.cluster.local
```

This confirmed that the Prometheus datasource configuration was included successfully.

---

# 32. Supplied Grafana Dashboard

The project contains the supplied dashboard file:

```text
grafana_dashboard.json
```

Dashboard title:

```text
Track System Application Monitoring
```

The JSON file was validated locally using PowerShell.

Example:

```powershell
$dashboard = Get-Content ".\grafana_dashboard.json" -Raw | ConvertFrom-Json
$dashboard.title
```

Result:

```text
Track System Application Monitoring
```

This confirms that the file contains valid JSON and the expected dashboard title.

---

# 33. Application Health Panel

The application health panel uses:

```promql
up{job="track-system"}
```

This Prometheus metric reports whether the configured scrape target is reachable.

Conceptually:

```text
1 = Prometheus can scrape the target

0 = Target is unavailable or cannot be scraped
```

The scrape job in Prometheus was intentionally named:

```text
track-system
```

to match this query.

---

# 34. CPU Usage Panel

The CPU query is:

```promql
sum(rate(container_cpu_usage_seconds_total{container=~".*(backend|frontend).*"}[5m])) by (container)
```

The query uses:

```text
container_cpu_usage_seconds_total
```

to evaluate application container CPU usage.

It targets containers matching:

```text
backend
frontend
```

---

# 35. Memory Usage Panel

The memory query is:

```promql
sum(container_memory_working_set_bytes{container=~".*(backend|frontend).*"}) by (container)
```

The metric:

```text
container_memory_working_set_bytes
```

represents current container working-set memory.

The query focuses on the Track System frontend and backend containers.

---

# 36. Database Storage Panel

The supplied assignment dashboard includes:

```promql
kube_persistentvolumeclaim_resource_requests_storage_bytes{persistentvolumeclaim="db-pvc"}
```

This query checks Kubernetes PersistentVolumeClaim requested storage for:

```text
db-pvc
```

---

# 37. RDS and db-pvc Architecture Difference

The target production architecture of this project uses:

```text
Amazon RDS PostgreSQL
```

and therefore does not require a PostgreSQL application PVC inside EKS.

However, the supplied dashboard requirement includes:

```text
db-pvc
```

The query is retained in:

```text
grafana_dashboard.json
```

for assignment compatibility.

This does not change the production architecture.

The production database remains:

```text
Amazon RDS PostgreSQL
```

---

# 38. Why the In-Cluster Database Was Not Restored

Creating:

```text
PostgreSQL Deployment
+
db-pvc
```

only to make the Grafana panel return data would conflict with the primary AWS architecture.

The project therefore prioritizes the required production architecture:

```text
Backend
   |
   v
Amazon RDS PostgreSQL
```

while retaining the supplied dashboard query for documentation and assignment compatibility.

---

# 39. Production RDS Monitoring Improvement

For a real AWS deployment, the database storage panel should ideally be adapted to a metric that represents Amazon RDS rather than a Kubernetes PVC.

That could be implemented through an AWS-aware monitoring integration or an RDS/CloudWatch metrics integration.

This is documented as a production improvement rather than falsely representing the Kubernetes PVC metric as RDS storage.

---

# 40. Dashboard Metric Summary

The dashboard currently contains:

| Panel | Metric |
|---|---|
| Application Health | `up` |
| CPU Usage | `container_cpu_usage_seconds_total` |
| Memory Usage | `container_memory_working_set_bytes` |
| Database Storage | `kube_persistentvolumeclaim_resource_requests_storage_bytes` |

---

# 41. Prometheus Helm Validation

The Prometheus chart was checked using:

```powershell
helm lint .\prometheus -f .\monitoring\prometheus-values.yaml
```

Result:

```text
1 chart(s) linted, 0 chart(s) failed
```

This confirms the Helm chart and supplied values passed Helm lint validation.

---

# 42. Prometheus Helm Rendering

The Prometheus chart was rendered locally using:

```powershell
helm template prometheus .\prometheus `
  --namespace monitoring `
  -f .\monitoring\prometheus-values.yaml
```

This allows the generated Kubernetes manifests to be checked without connecting to EKS.

---

# 43. Grafana Helm Validation

Grafana was checked using:

```powershell
helm lint .\grafana -f .\monitoring\grafana-values.yaml
```

Result:

```text
1 chart(s) linted, 0 chart(s) failed
```

---

# 44. Grafana Helm Rendering

Grafana was rendered locally using:

```powershell
helm template grafana .\grafana `
  --namespace monitoring `
  -f .\monitoring\grafana-values.yaml
```

No live Kubernetes cluster is required for this rendering operation.

---

# 45. Rendered Manifest Validation

Temporary rendered manifests were used during validation to confirm important configuration.

Prometheus target check:

```powershell
Select-String `
  -Path ".\monitoring\rendered-prometheus.yaml" `
  -Pattern "backend.track-system.svc.cluster.local:8000"
```

The target was found successfully.

---

# 46. Prometheus Job Check

Validation:

```powershell
Select-String `
  -Path ".\monitoring\rendered-prometheus.yaml" `
  -Pattern "track-system"
```

The generated configuration included:

```text
job_name: track-system
```

---

# 47. Grafana Datasource Check

Validation:

```powershell
Select-String `
  -Path ".\monitoring\rendered-grafana.yaml" `
  -Pattern "track-system-prometheus"
```

The expected Prometheus datasource URL was found.

---

# 48. Temporary Rendered Files

The locally rendered files:

```text
rendered-prometheus.yaml
rendered-grafana.yaml
```

were used only for testing.

They were removed after validation because they are generated artifacts and can be recreated using:

```text
helm template
```

The source-of-truth configuration remains:

```text
prometheus-values.yaml
grafana-values.yaml
```

---

# 49. Local Metrics Validation

Before preparing Kubernetes monitoring, the backend metrics endpoint was tested during Docker-based local application validation.

Endpoint:

```text
http://localhost:8000/metrics
```

The endpoint was available successfully.

This confirmed that the backend exposes data that Prometheus can scrape.

---

# 50. Target Monitoring Deployment

In a real EKS environment, the intended order is:

```text
1. Create monitoring namespace
        |
        v
2. Install Prometheus
        |
        v
3. Verify Prometheus Pods
        |
        v
4. Confirm Track System target
        |
        v
5. Install Grafana
        |
        v
6. Configure / verify Prometheus datasource
        |
        v
7. Import grafana_dashboard.json
        |
        v
8. Verify dashboard panels
```

---

# 51. Prometheus Installation

Target Helm deployment is conceptually:

```bash
helm upgrade \
  --install prometheus \
  ./prometheus \
  --namespace monitoring \
  --create-namespace \
  -f ./monitoring/prometheus-values.yaml
```

This installation requires a working Kubernetes/EKS cluster.

---

# 52. Grafana Installation

Target Helm deployment:

```bash
helm upgrade \
  --install grafana \
  ./grafana \
  --namespace monitoring \
  --create-namespace \
  -f ./monitoring/grafana-values.yaml
```

---

# 53. Verify Monitoring Pods

After a real deployment:

```bash
kubectl get pods -n monitoring
```

The expected environment should contain running Prometheus and Grafana workloads.

---

# 54. Verify Monitoring Services

Command:

```bash
kubectl get svc -n monitoring
```

This allows verification of the Prometheus and Grafana internal Kubernetes Services.

---

# 55. Prometheus Target Verification

After installation, the Prometheus Targets view should show:

```text
job = track-system
```

with target:

```text
backend.track-system.svc.cluster.local:8000
```

Target status should be:

```text
UP
```

in a successful live EKS deployment.

This live status has not been claimed in the current non-AWS environment.

---

# 56. Grafana Dashboard Import

The supplied JSON dashboard can be imported into Grafana.

File:

```text
grafana_dashboard.json
```

Expected dashboard title:

```text
Track System Application Monitoring
```

The Prometheus datasource must be selected or provisioned before the panels can display live data.

---

# 57. Grafana Access During Testing

In a private/internal monitoring configuration, Grafana can be accessed for administrative testing using Kubernetes port forwarding.

Conceptual command:

```bash
kubectl port-forward \
  -n monitoring \
  service/grafana \
  3000:80
```

Then access:

```text
http://localhost:3000
```

The exact service name should be confirmed from the deployed Helm release before use.

---

# 58. Production Exposure Consideration

Grafana does not have to be publicly exposed to the entire internet.

Possible production options include:

```text
Port forwarding for administrators
Private Load Balancer
VPN access
Authenticated Ingress
Restricted ALB
```

The appropriate method depends on production security requirements.

---

# 59. Monitoring Security

Monitoring configuration follows several security considerations:

- Grafana password is not hardcoded in Git.
- Prometheus uses internal Kubernetes networking.
- Grafana connects to Prometheus using cluster DNS.
- Monitoring workloads use a dedicated namespace.
- Backend metrics are exposed through an internal Service in Kubernetes.
- AWS credentials are not required inside Grafana configuration.
- Generated rendered manifests are not treated as source configuration.

---

# 60. Monitoring Failure Troubleshooting

If the Grafana dashboard displays no application metrics, verify:

```text
Backend Pod status
Backend Service
/metrics endpoint
Prometheus target configuration
Prometheus target status
Grafana datasource
PromQL query
```

---

# 61. Backend Metrics Troubleshooting

Check backend Pods:

```bash
kubectl get pods -n track-system
```

Check backend Service:

```bash
kubectl get svc backend -n track-system
```

Check application logs:

```bash
kubectl logs <backend-pod> -n track-system
```

---

# 62. Prometheus Troubleshooting

Check monitoring Pods:

```bash
kubectl get pods -n monitoring
```

Check Prometheus Service:

```bash
kubectl get svc -n monitoring
```

Review Prometheus Pod logs if needed:

```bash
kubectl logs <prometheus-pod> -n monitoring
```

---

# 63. Grafana Troubleshooting

Check Grafana Pod:

```bash
kubectl get pods -n monitoring
```

Inspect Grafana logs:

```bash
kubectl logs <grafana-pod> -n monitoring
```

Verify the datasource URL:

```text
http://track-system-prometheus.monitoring.svc.cluster.local
```

---

# 64. Current Monitoring Status

Successfully completed:

```text
Backend /metrics endpoint      VALIDATED LOCALLY
Prometheus values              COMPLETE
Grafana values                 COMPLETE
Prometheus Helm lint           PASS
Grafana Helm lint              PASS
Prometheus Helm render         PASS
Grafana Helm render            PASS
Backend target render check    PASS
Grafana datasource check       PASS
Dashboard JSON validation      PASS
PromQL query validation        PASS
```

---

# 65. AWS-Dependent Monitoring Status

The following require a real EKS environment:

```text
Prometheus live Pods
Grafana live Pods
Prometheus Target = UP
Live CPU metrics
Live memory metrics
Live Grafana panels
Live EKS dashboard screenshot
```

These items are not represented as completed without an AWS deployment.

---

# 66. Observability Requirement Mapping

The project prepares the required monitoring stack:

```text
Prometheus
+
Grafana
```

Target namespace:

```text
monitoring
```

Backend scrape endpoint:

```text
/metrics
```

Dashboard:

```text
grafana_dashboard.json
```

The configuration includes application health, CPU, memory, and the supplied database-storage query.

---

# 67. Monitoring Data Flow Summary

```text
Backend Container
       |
       | Node.js metrics
       v
/metrics
       |
       v
Backend Kubernetes Service
       |
       v
Prometheus
       |
       | PromQL
       v
Grafana
       |
       v
Track System Dashboard
```

---

# 68. Monitoring Validation Summary

| Component | Validation | Status |
|---|---|---|
| Backend metrics endpoint | Local runtime | PASS |
| Prometheus values | Helm lint | PASS |
| Prometheus manifests | Helm template | PASS |
| Track System target | Rendered manifest inspection | PASS |
| Grafana values | Helm lint | PASS |
| Grafana manifests | Helm template | PASS |
| Prometheus datasource | Rendered manifest inspection | PASS |
| Dashboard JSON | JSON parsing | PASS |
| Application health PromQL | Query inspection | PASS |
| CPU PromQL | Query inspection | PASS |
| Memory PromQL | Query inspection | PASS |
| Storage PromQL | Query inspection | PASS |

---

# 69. Future Improvements

A production monitoring implementation could additionally include:

```text
Alertmanager
AWS RDS metrics
CloudWatch integration
Application request rate
HTTP latency
HTTP error rate
Database connection metrics
Grafana authentication integration
Persistent Prometheus storage
Persistent Grafana storage
TLS
Monitoring alerts
```

---

# 70. Summary

The Track System monitoring design uses:

```text
Prometheus
     |
     v
Metrics Collection

Grafana
     |
     v
Visualization
```

Prometheus is configured to scrape the backend at:

```text
backend.track-system.svc.cluster.local:8000/metrics
```

using:

```text
job_name: track-system
```

Grafana is configured with Prometheus as its default datasource.

The supplied:

```text
grafana_dashboard.json
```

has been validated and contains the required application health, CPU, memory, and storage queries.

The monitoring configuration has been locally linted and rendered successfully and is ready for installation when a working Amazon EKS environment becomes available.