# Docker and deployment checklist

- Prefer non-root runtime users.
- Avoid privileged containers and unnecessary Linux capabilities.
- Do not bake secrets into Dockerfile layers or image build args.
- Pin base images and scan images/dependencies.
- Expose only required ports; bind internal services to private networks.
- Use read-only filesystems and resource limits where practical.
- Review mounted host paths and Docker socket exposure.
- Keep health/debug endpoints free of sensitive details.
