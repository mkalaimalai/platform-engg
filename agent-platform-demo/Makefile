SHELL := /bin/bash

PAPERCLIP_DIR  ?= $(HOME)/github-repos/ai-tools/paperclip
PAPERCLIP_URL  ?= http://localhost:3100
LOCALSTACK_URL ?= http://localhost:4566
K3D_CLUSTER    ?= platform-demo
ARGOCD_NS      ?= argocd

.PHONY: bootstrap demo teardown clean template-check approve-agents

template-check:
	pnpm --prefix $(PAPERCLIP_DIR) paperclipai company import $(CURDIR)/paperclip-template --dry-run

bootstrap:
	@echo "==> Starting local services (LocalStack, registry, Prometheus, Grafana, Backstage)"
	docker compose up -d
	@echo "==> Waiting for LocalStack…"
	@for i in $$(seq 1 30); do \
	  curl -sf $(LOCALSTACK_URL)/_localstack/health | grep -q '"ecr"' && break; \
	  sleep 2; \
	done
	@echo "==> Ensuring k3d cluster $(K3D_CLUSTER)"
	@k3d cluster list | grep -q "^$(K3D_CLUSTER) " || \
	  k3d cluster create $(K3D_CLUSTER) --port "8080:80@loadbalancer" --agents 1
	@echo "==> Installing Argo CD"
	kubectl create namespace $(ARGOCD_NS) --dry-run=client -o yaml | kubectl apply -f -
	kubectl apply --server-side --force-conflicts -n $(ARGOCD_NS) -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
	kubectl -n $(ARGOCD_NS) rollout status deploy/argocd-server --timeout=300s
	@echo "==> Installing Argo Rollouts"
	kubectl create namespace argo-rollouts --dry-run=client -o yaml | kubectl apply -f -
	kubectl apply --server-side --force-conflicts -n argo-rollouts -f https://github.com/argoproj/argo-rollouts/releases/latest/download/install.yaml
	@echo "==> Capturing Argo CD admin password"
	kubectl -n $(ARGOCD_NS) get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d > .argocd-password
	@echo "==> Starting local Paperclip (pnpm dev)"
	@if [ ! -f .paperclip-pid ] || ! kill -0 $$(cat .paperclip-pid 2>/dev/null) 2>/dev/null; then \
	  ( cd $(PAPERCLIP_DIR) && pnpm dev >/tmp/paperclip.log 2>&1 & echo $$! ) > .paperclip-pid; \
	fi
	@for i in $$(seq 1 30); do \
	  curl -sf $(PAPERCLIP_URL)/health && break; \
	  sleep 2; \
	done
	@echo "==> Dry-run import"
	$(MAKE) template-check
	@echo "==> Importing template as a new company"
	pnpm --prefix $(PAPERCLIP_DIR) paperclipai company import $(CURDIR)/paperclip-template --target new --yes \
	  | tee /tmp/pc-import.log
	@curl -sf $(PAPERCLIP_URL)/api/companies \
	  | jq -r '[.[] | select(.name=="Platform Demo")] | last.id' \
	  > .paperclip-company-id
	@echo "==> Captured company id: $$(cat .paperclip-company-id)"
	@$(MAKE) approve-agents
	@echo "==> Ready. Run: make demo NAME=<service-name>"

# Activate all pending-approval agents by creating + approving a hire approval per agent.
approve-agents:
	@CID=$$(cat .paperclip-company-id); \
	  curl -sf "$(PAPERCLIP_URL)/api/companies/$$CID/agents" \
	  | jq -r '.[] | select(.status=="pending_approval") | "\(.id) \(.name)"' \
	  | while read aid name; do \
	      body=$$(jq -n --arg aid "$$aid" --arg n "$$name" '{type:"hire_agent", payload:{agentId:$$aid, name:$$n}}'); \
	      appr=$$(curl -sf -X POST "$(PAPERCLIP_URL)/api/companies/$$CID/approvals" -H 'Content-Type: application/json' -d "$$body" | jq -r '.id // empty'); \
	      if [ -n "$$appr" ]; then \
	        curl -sf -X POST "$(PAPERCLIP_URL)/api/approvals/$$appr/approve" -H 'Content-Type: application/json' -d '{}' >/dev/null; \
	        echo "approved: $$name"; \
	      fi; \
	    done

demo:
	@test -n "$(NAME)" || (echo "NAME=<service-name> is required" && exit 1)
	@test -f .env && set -a && . ./.env && set +a; \
	  CID=$$(cat .paperclip-company-id); \
	  bash adapters/ceo_fanout.sh --name $(NAME) --company-id $$CID
	@echo "==> Watching tickets (Ctrl-C to stop)"
	@CID=$$(cat .paperclip-company-id); \
	  while true; do \
	    curl -sf $(PAPERCLIP_URL)/api/companies/$$CID/issues \
	      | jq '[.[] | {agent: .assignee, status: .status, title: .title}]'; \
	    sleep 5; \
	  done

teardown:
	@echo "==> Destroying per-service Terraform state"
	@for d in demo-output/*/infra; do \
	  [ -d "$$d" ] && (cd "$$d" && tofu destroy -auto-approve 2>/dev/null || true); \
	done
	-@k3d cluster delete $(K3D_CLUSTER) 2>/dev/null || true
	-@docker compose down -v
	-@kill $$(cat .paperclip-pid 2>/dev/null) 2>/dev/null || true
	-@rm -f .paperclip-company-id .paperclip-pid .argocd-password

clean:
	rm -rf demo-output/
