# Security Architecture (`media-sdk`)

## 1. Fail-Closed Controls
1. **Transport & SSRF**: Strict `https://` only; block IPv4/IPv6 loopback, RFC 1918, link-local (`169.254.0.0/16`, `fe80::/10`), IPv6 ULA (`fc00::/7`), IPv4-mapped IPv6 (`::ffff:...`), CGNAT (`100.64.0.0/10`), cloud metadata, and local TLDs.
2. **DNS Rebinding & Redirect Validation**: Validate resolved IP at connection time and re-validate every `3xx` redirect target against `UrlSecurityValidator` and `allowed_domains` before following.
3. **Configuration & Path Safety**: Reject `..`, leading `/`, and `\` in `configuration_files`; forbid remote executable `entrypoint.target` URLs; reject script injection (`javascript:`, `<script`, `eval(`, `__proto__`) in `selector-config`.
4. **Trust, Anti-Rollback & Expiry**: Enforce Ed25519 signature verification (via injected `SignatureVerifier`), monotonic `config_version`, and `expires_at` checks.
5. **Redaction**: Structured logger redacts `Authorization`, `Cookie`, `Set-Cookie`, `X-Api-Key`, and token query parameters.
6. **Lawful Boundary**: Zero anti-bot bypass, CAPTCHA solving, proxy evasion, or DRM circumvention.
