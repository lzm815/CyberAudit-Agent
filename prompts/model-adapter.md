# Model adapter contract (provider-neutral)

The workflow may optionally use a specialized security model when an official,
authorized API is available. No vendor endpoint, model identifier, or API key
is assumed by this repository.

Input:
- Redacted finding metadata
- Minimal relevant code excerpt
- Repository language/framework metadata
- Explicit instruction for read-only analysis

Output JSON:
{
  "assessment": "confirmed|likely|unconfirmed|false_positive",
  "severity": "CRITICAL|HIGH|MEDIUM|LOW|INFO",
  "confidence": "HIGH|MEDIUM|LOW",
  "reasoning_summary": "concise explanation",
  "evidence": [{"path": "relative/path", "line": 1, "detail": "redacted"}],
  "remediation": ["specific safe change"],
  "tests": ["local regression test"]
}

Never send full repositories, credentials, production data or customer data by
default. Validate the provider's data retention, region, access control and
contractual terms before enabling any external model.
