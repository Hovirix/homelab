---
name: incident-investigation
description: Investigates HX Lab outages, slowness, alerts, errors, and restarts using live or historical telemetry.
---

# Investigate a service incident

- Confirm the service and time window. Use repo configuration for expected topology and telemetry for actual placement and health.
- Discover available metrics and Loki labels in Grafana. Start with service health and logs; follow anomalies into host metrics or dependencies when warranted.
- Align timestamps, compare with a healthy window when useful, and seek independent evidence before naming a cause.

Report the finding, confidence, and strongest timestamped evidence. Mention telemetry gaps only when they limit the conclusion.
