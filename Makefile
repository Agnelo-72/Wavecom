start:
	@echo "Starting infrastructure.."
	podman kube play kube/authentik.yaml || true
	podman kube play kube/services.yaml || true
	podman kube play kube/saml.yaml || true

stop:
	@echo "Stopping services..."
	podman kube down kube/services.yaml || true
	podman kube down kube/authentik.yaml || true
	podman kube down kube/saml.yaml || true

clean: stop
	@echo "Cleaning volumes and data..."
	rm -rf ./pgdata ./data
