#!/usr/bin/env bash
set -euo pipefail

cache_dir="${UP_CACHE_DIR:-$HOME/.up/cache/xpkg.crossplane.io}"

provider_version() {
  local package="$1"
  yq -r ".spec.dependsOn[] | select(.package == \"xpkg.crossplane.io/crossplane-contrib/${package}\").version" upbound.yaml
}

ec2_version="$(provider_version provider-aws-ec2)"
eks_version="$(provider_version provider-aws-eks)"

launch_template_crd="${cache_dir}/crossplane-contrib/provider-aws-ec2@${ec2_version}/launchtemplates.ec2.aws.m.upbound.io.yaml"
node_group_crd="${cache_dir}/crossplane-contrib/provider-aws-eks@${eks_version}/nodegroups.eks.aws.m.upbound.io.yaml"

require_file() {
  local path="$1"
  if [[ ! -f "$path" ]]; then
    echo "missing provider CRD: $path" >&2
    exit 1
  fi
}

expect_type() {
  local label="$1"
  local file="$2"
  local query="$3"
  local expected="$4"
  local actual

  actual="$(yq -r "$query" "$file")"
  if [[ "$actual" != "$expected" ]]; then
    echo "${label}: expected ${expected}, got ${actual}" >&2
    exit 1
  fi

  echo "${label}: ${actual}"
}

for crd in "$launch_template_crd" "$node_group_crd"; do
  require_file "$crd"
done

lt_for_provider='.spec.versions[] | select(.name == "v1beta1").schema.openAPIV3Schema.properties.spec.properties.forProvider.properties'
ng_for_provider='.spec.versions[] | select(.name == "v1beta1").schema.openAPIV3Schema.properties.spec.properties.forProvider.properties'

expect_type "LaunchTemplate.cpuOptions" "$launch_template_crd" "${lt_for_provider}.cpuOptions.type" "object"
expect_type "LaunchTemplate.cpuOptions.nestedVirtualization" "$launch_template_crd" "${lt_for_provider}.cpuOptions.properties.nestedVirtualization.type" "string"
expect_type "LaunchTemplate.metadataOptions" "$launch_template_crd" "${lt_for_provider}.metadataOptions.type" "object"
expect_type "LaunchTemplate.blockDeviceMappings" "$launch_template_crd" "${lt_for_provider}.blockDeviceMappings.type" "array"
expect_type "LaunchTemplate.blockDeviceMappings.ebs" "$launch_template_crd" "${lt_for_provider}.blockDeviceMappings.items.properties.ebs.type" "object"

expect_type "NodeGroup.launchTemplate" "$node_group_crd" "${ng_for_provider}.launchTemplate.type" "object"
expect_type "NodeGroup.scalingConfig" "$node_group_crd" "${ng_for_provider}.scalingConfig.type" "object"
expect_type "NodeGroup.taint" "$node_group_crd" "${ng_for_provider}.taint.type" "array"
expect_type "NodeGroup.updateConfig" "$node_group_crd" "${ng_for_provider}.updateConfig.type" "object"
