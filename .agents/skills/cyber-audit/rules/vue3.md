# Vue 3 security review checklist

- Search for `v-html`, `innerHTML`, `outerHTML` and unsafe template compilation.
- Ensure untrusted content is rendered as text or sanitized with a maintained sanitizer.
- Validate URL schemes and destinations before assigning user-controlled values to href/src/navigation.
- Never embed server secrets in `VITE_*` variables; frontend build variables are public.
- Treat route guards as UX only; backend APIs must enforce authorization.
- Review token storage, refresh flow, expiry, logout and XSS exposure.
- Avoid logging access tokens, personal data or sensitive API responses.
- Review postMessage origin checks and iframe sandboxing.
- Inspect dependency advisories using lockfiles and `npm audit`.
- Ensure production source maps and debug endpoints follow the deployment policy.
