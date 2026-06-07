



Reference: WT2601DOPS

Position: DevOps Engineer (m/f/d)


## Practical Challenge

This challenge is designed to evaluate your practical skills in systems integration, container
orchestration, and identity management, as well as your problem-solving methodology.

## Objective

Design and deploy a working SAML-based authentication system using Podman and
Kubernetes YAML manifests (podman kube play). The system must demonstrate an
end-to-end SAML authentication flow utilizing the provided toolset.

You are entirely free to design the architecture. There is no prescribed topology—only the
requirements and constraints outlined below.

## Toolset

You must utilize all the following components. How they interconnect and communicate is
your design decision.


## Component Role Reference
## External
## SAML
## SAML/SCIM
management platform
(self-hosted). You are
free to choose the
specific tool.
Tool-specific documentation
## Authentik
Identity Provider (IdP).
## Reference
architecture provided;
adapt to Kubernetes
## YAML.
https://docs.goauthentik.io/install-confi
g/install/docker-compose/

© 2026 Wavecom | All rights reserved
WT2601DOPS - Practical Challenge
https://www.wavecom.com




## Whoami
Lightweight HTTP
service that proves
authentication
success.
traefik/whoami container image
## Traefik
Reverse proxy and
ingress gateway acting
as the single entry
point.
https://doc.traefik.io/traefik/
PostgreSQL
Relational database
(shared or dedicated
instances).
Official postgres container image


Note: Some reference links provide Docker Compose guides. Part of the challenge is
translating and adapting these configurations into Kubernetes YAML manifests compatible
with podman kube play.

## Requirements

## Deployment Constraints

● Deploy all components using podman kube play via Kubernetes YAML manifests
(e.g., Pod or Deployment kinds).
● Provide a single Makefile with start, stop, and clean targets that reliably deploys the
entire system from a clean state.
● Ensure the system is entirely self-contained, requiring no external dependencies
other than Podman and standard Linux tooling.
● Execute the deployment without root privileges (rootless Podman).
● Handle all startup dependencies between services natively (e.g., ensuring database
readiness before dependent services start).
● Configure the tools directly. No new services or application code development is
required.
● Optional but recommended: Implement automated database migrations.
● Optional: Use self-signed TLS certificates.

## Authentication Flow

● Restrict access to the Whoami service so that it is only reachable after a successful
SAML authentication.
● Ensure the system can prove end-to-end SAML authentication during the technical
interview via a live browser demonstration.

© 2026 Wavecom | All rights reserved
WT2601DOPS - Practical Challenge
https://www.wavecom.com





## Deliverables

Please provide your submission in a Git repository containing the following items:

- kube/ directory: Contains all Kubernetes YAML manifests compatible with podman
kube play.
- Makefile: An idempotent deployment script that controls the infrastructure
lifecycle.
- README.md: Must include your answers to the theoretical questions, step-by-step
deployment instructions, and clear procedures for verifying the system is working.
- docs/challenge.md: Include this original instruction file verbatim in your repository.
Do not modify it.

## Theoretical Questions

Please answer the following questions in your README.md. We are looking for clear,
architectural thinking rather than textbook definitions.

- Walk through the request lifecycle: How do Traefik and Authentik interact to block
an unauthenticated request, redirect the user to the SAML provider, and eventually
grant access to the backend service?
- When translating this architecture from standard Docker Compose to Kubernetes
manifests for podman kube play, how will you handle internal DNS and service
discovery between Traefik, Authentik, the External SAML provider, and
PostgreSQL?
- Imagine you run your Makefile, all containers start, and you successfully
authenticate against your SAML provider. However, instead of seeing the Whoami
page, your browser displays a 502 Bad Gateway from Traefik. What is your
step-by-step methodology for isolating the failure within this specific toolset?

## Time Expectation

This challenge is scoped to take approximately 3 to 4 hours. We recommend focusing your
time on understanding the end-to-end authentication flow and leveraging the rich
documentation provided by the toolset.


© 2026 Wavecom | All rights reserved
WT2601DOPS - Practical Challenge
https://www.wavecom.com
