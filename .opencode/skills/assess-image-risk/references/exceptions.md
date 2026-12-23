# Image vulnerability exceptions

- Propose temporary acceptance only with evidence for the trade-off and a concrete reassessment trigger. Give the deployment, reviewed digest, each CVE and exact affected package/version, owner, rationale, evidence links, and exact expiry date (default: 30 days). Group only findings with the same cause and rationale. Approval is separate from merging or deploying.
- After explicit owner approval of that scope, update `security/ignore/incus_instance.<resource>.yaml`. Use `id`, `owner`, `statement`, `expired_at` (unquoted `YYYY-MM-DD`), and exact versioned `purls` or narrow `paths` supported by Trivy. Record the digest, links, residual risk, and trigger in `statement`. Rerun the scan and gate; never bypass the gate or renew automatically.
- Explain that the exception is not digest-bound and unchanged deployments may not be reassessed on every PR. Reassess on changes to image, exposure, privileges, or advisories.
