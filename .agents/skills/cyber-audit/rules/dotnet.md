# .NET security review checklist

- Authorization: every sensitive endpoint enforces server-side policy/role/resource ownership.
- Authentication: JWT signature, issuer, audience, expiration, allowed algorithms and key rotation are validated.
- Data access: parameterized SQL; no user-controlled SQL fragments, identifiers or unsafe dynamic ordering.
- Input validation: DTO validation, length/range constraints, canonicalization and business invariants.
- Output: avoid leaking stack traces, secrets, connection strings or personal data in errors/logs.
- File handling: generated storage names, path traversal defense, content validation, size limits, malware scanning where appropriate.
- Serialization: avoid unsafe polymorphic deserialization and unrestricted type metadata.
- HTTP clients: review SSRF risk when users influence destination URLs; restrict schemes/hosts and handle redirects carefully.
- CORS/CSRF: explicit trusted origins; cookie-authenticated state-changing requests use CSRF defenses.
- Cookies: Secure, HttpOnly and appropriate SameSite settings.
- Secrets: use environment/secret stores; never commit credentials.
- Dependencies: inspect direct and transitive NuGet advisories and supported framework versions.
- Operations: least privilege, secure headers, HTTPS, rate limiting, health endpoints without sensitive details.
