# WT2601DOPS — SAML Authentication Infrastructure

End-to-end SAML authentication system using Podman, Authentik, Traefik, and Auth0. Unauthenticated requests to the Whoami service are intercepted by Traefik, delegated to Authentik, and resolved via a SAML federation with Auth0 as the external Identity Provider.

---

## Architecture Overview

```
Browser → Traefik :8080 → ForwardAuth → Authentik :9000
                                              ↓
                                         Auth0 (SAML IdP)
                                              ↓
                                    SAMLResponse → Authentik
                                              ↓
                                    Traefik grants access
                                              ↓
                                         Whoami :81
```

Two Podman pods run the entire system:

`authentik-pod` runs Postgres, Redis, the Authentik server, and the Authentik worker — all sharing the same network namespace via `127.0.0.1`.

`services-pod` runs Traefik and Whoami in the same pod, also communicating over `127.0.0.1`.

---

## Prerequisites

- Podman installed (rootless)
- Port 8080 and 9000 available on the host

---

## Deployment

### 1. Clone the repository

```bash
git clone <repo-url>
cd wavecom
```

### 2. Start the infrastructure

```bash
make start
```

This starts `authentik-pod` first (Postgres, Redis, Authentik server and worker), then `services-pod` (Traefik and Whoami). Wait approximately 30 seconds for Authentik to complete database migrations.

### 3. Initial Authentik setup

Access `http://<host-ip>:9000/if/flow/initial-setup/` and create the admin account.

### 4. Configure the SAML Source (Auth0)

In the Authentik admin panel (`http://<host-ip>:9000/if/admin/`):

Go to Directory → Federation and Social login → Create → SAML Source and fill in:

- **Name**: Auth0
- **Slug**: auth0
- **SSO URL**: the Identity Provider Login URL from your Auth0 SAML2 Web App addon
- **Issuer**: the Issuer value from Auth0 (e.g. `urn:dev-xxxx.eu.auth0.com`)
- **Binding Type**: Post-auto binding
- **Verification Certificate**: import the Auth0 certificate
- **Advanced protocol settings**: enable **Allow IDP-initiated logins**

### 5. Configure Auth0

In the Auth0 dashboard, create a SAML2 Web App addon with:

- **Application Callback URL**: `http://<host-ip>:9000/source/saml/auth0/acs/`
- **Settings JSON**:

```json
{
  "audience": "http://<host-ip>:9000/source/saml/auth0/",
  "recipient": "http://<host-ip>:9000/source/saml/auth0/acs/",
  "mappings": {
    "email": "http://schemas.xmlsoap.org/ws/2005/05/identity/claims/emailaddress",
    "name": "http://schemas.xmlsoap.org/ws/2005/05/identity/claims/name"
  }
}
```

### 6. Configure new users as Internal

In Authentik, go to Flows and Stages → Flows → `default-source-enrollment` → Stage Bindings → edit `default-source-enrollment-write` → set **User type** to **Internal**.

---

## Verifying the System

1. Open `http://<host-ip>:8080` in a browser
2. Traefik intercepts the request and redirects to Authentik
3. Click **Continue to Auth0**
4. Authenticate with your identity provider in Auth0
5. Accept the security warning (HTTP in dev environment) and click **Send anyway**
6. Authentik processes the SAMLResponse and grants access
7. The Whoami page displays with `X-Authentik-Username` in the headers

To stop:

```bash
make stop
```

To stop and remove all data:

```bash
make clean
```

---

## Theoretical Questions

### 1. Request lifecycle: how Traefik and Authentik interact

When a browser hits `http://<host>:8080`, Traefik matches the router rule and sees the `authentik-auth` ForwardAuth middleware. Before proxying the request to Whoami, Traefik makes a subrequest to `http://<host>:9000/outpost.goauthentik.io/auth/traefik`. The Authentik outpost checks the session cookie. If no valid session exists, it returns a 302 redirect response — Traefik passes this back to the browser, which follows it to Authentik's authentication flow.

The user lands on Authentik's login page where the Auth0 SAML source is available. Clicking it triggers Authentik to build a SAMLRequest and redirect the browser to Auth0's SSO URL. The user authenticates at Auth0 (which may chain to Google or another provider). Auth0 then POSTs a signed SAMLResponse back to Authentik's ACS endpoint (`/source/saml/auth0/acs/`).

Authentik validates the assertion signature against the stored Auth0 certificate, resolves or creates the local user, and establishes a session. The browser is then redirected back to the original URL. Traefik's next ForwardAuth check finds a valid session and returns 200 — this time Traefik proxies the request to Whoami and attaches the `X-Authentik-Username`, `X-Authentik-Email`, and `X-Authentik-Groups` headers from the response.

### 2. Internal DNS and service discovery with podman kube play

In a standard Docker Compose setup, each service gets its own hostname on a shared network. With `podman kube play`, a Pod groups all containers into a shared network namespace — they communicate over `localhost` (`127.0.0.1`) rather than by service name.

This means Authentik connects to Postgres at `127.0.0.1:5432` and to Redis at `127.0.0.1:6379`, not via `postgres` or `redis` hostnames. Traefik reaches Whoami at `127.0.0.1:81`. The ForwardAuth address in Traefik's config points to the host IP (`172.24.177.40:9000`) because it crosses pod boundaries — `services-pod` must reach `authentik-pod` over the host network.

Auth0 is an external SaaS, so it communicates over the internet to the host IP on port 9000.

The trade-off is that this single-pod-per-logical-group topology is simpler than multi-pod with DNS, but requires the host IP to be stable for cross-pod communication.

### 3. Debugging a 502 Bad Gateway after successful SAML authentication

A 502 means Traefik authenticated the user successfully but cannot reach the backend service. The isolation methodology is:

First, confirm the authentication side worked by checking whether the session cookie is present in the browser and whether Authentik logs show a successful flow completion (`podman logs authentik-pod-authentik-server`).

Second, isolate whether the problem is the ForwardAuth or the backend proxy. A 502 on the ForwardAuth subrequest looks different from a 502 on the actual backend call — inspect Traefik's access logs (`podman logs services-pod-traefik`) to see which upstream is failing and what the connection error is.

Third, test the backend directly from inside the pod. Since Traefik and Whoami share a pod, run `podman exec services-pod-traefik wget -qO- http://127.0.0.1:81` to verify Whoami is responding. If this fails, the Whoami container crashed or is listening on the wrong port.

Fourth, check the Traefik dynamic configuration. A misconfigured `url` in the `services.yaml` loadBalancer (wrong port, wrong IP) would cause 502 even if Whoami is healthy. Verify with `podman exec services-pod-traefik cat /etc/traefik/dynamic/middlewares.yaml`.

Fifth, check resource constraints — if the pod is OOM-killed or the container restarted, `podman ps` shows a recent start time and `podman inspect` shows the exit code.
