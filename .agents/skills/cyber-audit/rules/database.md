# Database security checklist

- Use parameterized queries and ORM parameter binding.
- Check tenant isolation predicates on every tenant-scoped read/write.
- Avoid building SQL identifiers/order clauses directly from user input.
- Apply least-privilege database accounts and separate migration credentials.
- Avoid exposing database ports publicly.
- Encrypt connections and protect backups.
- Do not log passwords, tokens, connection strings or sensitive row data.
- Validate pagination limits and prevent unbounded queries.
