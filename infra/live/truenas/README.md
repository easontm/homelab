# TrueNAS live configuration

These units configure the shared [TrueNAS modules](../../modules/truenas/).
Each uses a separate R2 state key, `live/truenas/<unit>/terraform.tfstate`.

[truenas.hcl](truenas.hcl) generates the shared provider configuration and
reads `TRUENAS_API_URL` as a bare management hostname/IP. Authentication uses
`TRUENAS_API_KEY`, falling back to `TRUENAS_READONLY_API_KEY`. The environment
and R2 backend credentials are loaded through the repository's direnv setup.

Services use network outputs for bind addresses and hostname. Storage uses
identity outputs for dataset ownership. Dependency mocks are available only
for validation and rendering; plans and applies use actual upstream state.

Keep appliance-specific settings in these live inputs. Provider requirements
are maintained in [providers.tf](../../modules/truenas/providers.tf).
