SHELL := /bin/bash

PACKAGE ?= configuration-aws-eks-node-group
XRD_DIR := apis/eksnodegroups
COMPOSITION := $(XRD_DIR)/composition.yaml
DEFINITION := $(XRD_DIR)/definition.yaml
CONFIGURATION := $(XRD_DIR)/configuration.yaml
EXAMPLE_DEFAULT := examples/eksnodegroups/no-launch-template.yaml
RENDER_TESTS := $(wildcard tests/test-*)
E2E_TESTS := $(wildcard tests/e2etest-*)

clean:
	rm -rf _output
	rm -rf .up
	rm -f $(CONFIGURATION)

build:
	up project build

generate-configuration:
	@set -euo pipefail; \
	hops validate generate-configuration --path . --api-path "$(XRD_DIR)"

# Examples list - mirrors GitHub Actions workflow
# Format: example_path::observed_resources_path (observed_resources_path is optional)
EXAMPLES := \
	examples/eksnodegroups/no-launch-template.yaml:: \
	examples/eksnodegroups/no-launch-template.yaml::examples/eksnodegroups/no-launch-template/test/mocks/observed-resources/steps/1 \
	examples/eksnodegroups/agent-kata.yaml:: \
	examples/eksnodegroups/agent-kata.yaml::examples/eksnodegroups/agent-kata/test/mocks/observed-resources/steps/1 \
	examples/eksnodegroups/agent-kata.yaml::examples/eksnodegroups/agent-kata/test/mocks/observed-resources/steps/2 \
	examples/eksnodegroups/import.yaml:: \
	examples/eksnodegroups/import.yaml::examples/eksnodegroups/import/test/mocks/observed-resources/steps/1 \
	examples/eksnodegroups/import-observe.yaml::

INVALID_EXAMPLES := \
	examples/eksnodegroups/invalid/launch-template-instance-type-conflict.yaml \
	examples/eksnodegroups/invalid/launch-template-disk-size-conflict.yaml \
	examples/eksnodegroups/invalid/launch-template-remote-access-conflict.yaml \
	examples/eksnodegroups/invalid/custom-ami-version-conflict.yaml

# Render all examples.
render\:all:
	@set -euo pipefail; \
	for entry in $(EXAMPLES); do \
		example=$${entry%%::*}; \
		observed=$${entry#*::}; \
		if [ -n "$$observed" ]; then \
			echo "=== Rendering $$example with observed-resources $$observed ==="; \
			up composition render --xrd=$(DEFINITION) $(COMPOSITION) $$example --observed-resources=$$observed; \
		else \
			echo "=== Rendering $$example ==="; \
			up composition render --xrd=$(DEFINITION) $(COMPOSITION) $$example; \
		fi; \
		echo ""; \
	done

# Validate all examples.
validate\:all: generate-configuration
	@set -euo pipefail; \
	for entry in $(EXAMPLES); do \
		example=$${entry%%::*}; \
		observed=$${entry#*::}; \
		if [ -n "$$observed" ]; then \
			echo "=== Validating $$example with observed-resources $$observed ==="; \
			up composition render --xrd=$(DEFINITION) $(COMPOSITION) $$example \
				--observed-resources=$$observed --include-full-xr --quiet | \
				crossplane beta validate $(XRD_DIR) --error-on-missing-schemas -; \
		else \
			echo "=== Validating $$example ==="; \
			up composition render --xrd=$(DEFINITION) $(COMPOSITION) $$example \
				--include-full-xr --quiet | \
				crossplane beta validate $(XRD_DIR) --error-on-missing-schemas -; \
		fi; \
		echo ""; \
	done

.PHONY: render validate generate-configuration
render: ; @$(MAKE) 'render:all'
validate: ; @$(MAKE) generate-configuration 'validate:all'

render\:%:
	@example="examples/eksnodegroups/$*.yaml"; \
	up composition render --xrd=$(DEFINITION) $(COMPOSITION) $$example

validate\:%: generate-configuration
	@example="examples/eksnodegroups/$*.yaml"; \
	up composition render --xrd=$(DEFINITION) $(COMPOSITION) $$example \
		--include-full-xr --quiet | \
		crossplane beta validate $(XRD_DIR) --error-on-missing-schemas -

test: test-render test-provider-models test-invalid

test-render:
	up test run $(RENDER_TESTS)

test-provider-models:
	bash tests/provider-models/check.sh

test-invalid:
	@for example in $(INVALID_EXAMPLES); do \
		echo "=== Expecting render failure for $$example ==="; \
		if up composition render --xrd=$(DEFINITION) $(COMPOSITION) $$example > /tmp/eks-node-group-invalid.out 2>&1; then \
			cat /tmp/eks-node-group-invalid.out; \
			echo "Expected $$example to fail render"; \
			exit 1; \
		else \
			cat /tmp/eks-node-group-invalid.out; \
		fi; \
		echo ""; \
	done

e2e:
	up test run $(E2E_TESTS) --e2e

publish:
	@if [ -z "$(tag)" ]; then echo "Error: tag is not set. Usage: make publish tag=<version>"; exit 1; fi
	up project build --push --tag $(tag)
