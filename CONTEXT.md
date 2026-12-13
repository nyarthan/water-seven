# Water Seven

Water Seven describes one mixed-ownership workstation fleet and the authorities that make its configuration, credentials, and recovery reproducible across macOS and NixOS.

## Language

**Host**:
A named machine with a platform, hardware facts, and explicit local exceptions. Host identity does not select a software inventory or an application account.
_Avoid_: Profile, host role

**User**:
The managed Unix account and its shared applications, tools, integrations, and preferences. The same user environment applies on notebooks and test VMs.

**Platform**:
NixOS or nix-darwin, responsible for integrating the user environment with the operating system and desktop.

**Feature**:
A cohesive configuration concern with its platform implementations and colocated checks. Each feature contributes directly to the shared system or user environment, with platform-specific settings where needed.
_Avoid_: Work/personal profile

**Application context**:
An application's own account or work/personal selection, such as browser profiles, shell hooks, or Git includes. It is not machine-wide state.
_Avoid_: Host profile

**Device owner**:
The person or organization with authority over a physical workstation's firmware, operating system, disk recovery, and lifecycle. Ownership constrains configuration even when the device is not centrally managed.
_Avoid_: Host identity, MDM status

**Credential authority**:
The system or owner that issues, validates, and revokes a credential; copying a value into local storage does not transfer its authority.
_Avoid_: Secret store, source, vault

**Revocation domain**:
The set of credentials and access paths that must be reviewed together after one loss, compromise, or ownership change. It follows credential purpose and authority rather than host identity.
_Avoid_: Personal/work boundary, host boundary

**Declarative secret**:
A selected static value whose encrypted representation and delivery requirements are versioned with Water Seven while plaintext remains outside evaluation and builds.
_Avoid_: Every secret, vault entry

**Runtime credential**:
Short-lived access material created for a process or login session and renewed from its authority rather than restored from configuration.
_Avoid_: Declarative secret, backup secret

**Local credential broker**:
The platform facility that protects and releases application credentials during an unlocked session, such as macOS Keychain or a Linux Secret Service implementation. It is a delivery adapter, not the credential authority.
_Avoid_: Vault, authority

**Recovery credential**:
An independently protected credential used only when the normal hardware-backed or interactive path is unavailable.
_Avoid_: Backup password, fallback copy

**Recovery kit**:
The offline, separately stored material and inventory needed to recover a blank machine without relying on another configured Water Seven host or one available cloud account.
_Avoid_: Backup key
