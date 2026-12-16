# Security Policy (`media-sdk`)

## Mandatory Runtime Security Controls

1. **Network & SSRF Defense**: Enforce `https://` only, block loopback (`127.0.0.0/8`, `::1`), RFC 1918, link-local (`169.254.0.0/16`, `fe80::/10`), IPv6 ULA (`fc00::/7`), IPv4-mapped IPv6, CGNAT (`100.64.0.0/10`), and cloud metadata IPs. Re-validate resolved IPs at connect time and on every `3xx` redirect.
2. **Domain Allowlisting**: Plugins declaring `network:approved_domains` MUST only issue requests to domains explicitly listed in their manifest/config.
3. **Configuration Path Safety**: `configuration_files` MUST be relative paths without `..`, leading `/`, or drive letters.
4. **No Remote Code Execution**: Declarative JSON configs MUST NOT execute shell commands, JavaScript `eval`, or dynamic code.
5. **Integrity & Anti-Rollback**: Verify SHA-256 digests, Ed25519 signatures (when signed), `expires_at`, and monotonic `config_version`.

## Reporting Vulnerabilities
Report security issues privately to the maintainers without public exploit disclosure.
