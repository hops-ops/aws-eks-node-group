# aws-eks-node-group

`EKSNodeGroup` attaches one EKS managed node group to an existing EKS cluster for capacity lanes that need more host control than EKS Auto Mode provides.

## Why EKSNodeGroup?

**Without EKSNodeGroup:**
- Special runtime pools get folded into the cluster XR and blur cluster ownership with workload capacity.
- EKS Auto Mode remains excellent for general workloads but cannot customize managed node AMIs, container runtimes, or launch-template CPU options.
- AgentStack would have to own AWS capacity directly before it can validate Kata runtime readiness.

**With EKSNodeGroup:**
- The cluster stays owned by `AutoEKSCluster`, `EKSCluster`, or an external EKS install.
- Special pools such as `agent-kata` get their own IAM role, launch template, scaling config, labels, and taints.
- AgentStack can consume a runtime-pool contract instead of creating AWS node groups itself.

## The Journey

### Stage 1: Getting Started

Start with a simple managed node group and no launch template:

```yaml
apiVersion: aws.hops.ops.com.ai/v1alpha1
kind: EKSNodeGroup
metadata:
  name: standard-workers
  namespace: platform
spec:
  cluster:
    name: pat-local
    type: autoEksCluster
  region: us-east-1
  accountId: "123456789012"
  subnetIds:
    - subnet-0123456789abcdef0
  nodeGroup:
    name: standard-workers
    scaling:
      minSize: 1
      desiredSize: 1
      maxSize: 3
```

### Stage 2: Growing

Add labels, taints, and explicit instance types when a workload should target this pool intentionally. Managed node groups use an Auto Scaling group with desired capacity; v1 treats `desiredSize` as Crossplane-owned and does not install Cluster Autoscaler.

### Stage 3: Enterprise Scale

Use a launch template for controlled runtime pools. For `agent-kata`, the first implementation targets C8i/M8i/R8i instance families with nested virtualization enabled, IMDSv2 required, stable labels, and a hard taint:

```yaml
launchTemplate:
  enabled: true
  kata:
    bootstrapMode: al2023UserData
    runtimeClasses:
      - kata-qemu
    smokeTestRequired: true
  cpuOptions:
    nestedVirtualization: enabled
```

Do not mark Kata-backed templates production-ready until live smoke evidence proves node creation, `/dev/kvm`, RuntimeClass scheduling, and Kata pod readiness.

### Stage 4: Import Existing

Use `managementPolicies` without `Delete` and set external names or ARNs to observe an existing role, launch template, or node group. This supports gradual adoption without disrupting running clusters.

## Using EKSNodeGroup

Downstream stacks should consume `status.runtimePool` and the node labels/taints from the claim. AgentStack owns RuntimeClass rendering, `/dev/kvm` verification, Kata smoke tests, template gating, and Agent Sandbox install.

## Status

- `status.nodeGroup` reports the intended node group and, after render logic lands, provider-observed state.
- `status.nodeRole` reports the node role name and ARN.
- `status.launchTemplate` reports launch template identity and version.
- `status.runtimePool` reports bootstrap mode, runtime classes, smoke-test intent, selectors, and taints for AgentStack handoff.

The scaffold currently renders typed status only. IAM role, launch template, node group, and Usage resources are added by the render-logic task.

## Composed Resources

Planned composed resources:

- `iam.aws.m.upbound.io/v1beta1 Role` and policy attachments when `nodeRole.create` is true.
- `ec2.aws.m.upbound.io/v1beta1 LaunchTemplate` when `launchTemplate.enabled` is true.
- `eks.aws.m.upbound.io/v1beta1 NodeGroup` for the managed node group.
- `apiextensions.crossplane.io/v1alpha1 Usage` resources for deletion ordering.

## Development

```bash
make render
make validate
make test
```

## License

Apache-2.0
