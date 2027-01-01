# aws-eks-node-group

`EKSNodeGroup` attaches one Amazon EKS managed node group to an existing EKS cluster for capacity lanes that need more host control than EKS Auto Mode provides.

## Why EKSNodeGroup?

**Without EKSNodeGroup:**
- Special runtime pools get folded into the cluster XR and blur cluster ownership with workload capacity.
- EKS Auto Mode remains useful for general workloads, but it does not expose managed node group launch-template controls such as custom AMIs, user data, block devices, or CPU options.
- AgentStack would have to own AWS capacity directly before it could validate Kata runtime readiness.

**With EKSNodeGroup:**
- The cluster stays owned by `AutoEKSCluster`, `EKSCluster`, or an external EKS install.
- Special pools such as `agent-kata` get their own IAM role, launch template, scaling config, labels, and taints.
- AgentStack can consume a runtime-pool contract instead of creating AWS node groups itself.

## The Journey

### Stage 1: Getting Started

Start with a standard managed node group and no launch template. This gives you an explicit EC2-backed capacity lane while keeping the cluster and general-purpose Auto Mode capacity separate.

```yaml
apiVersion: aws.hops.ops.com.ai/v1alpha1
kind: EKSNodeGroup
metadata:
  name: standard-workers
  namespace: platform
spec:
  providerConfigRef:
    name: pat-local
    kind: ProviderConfig
  cluster:
    name: pat-local
    type: autoEksCluster
  region: us-east-1
  accountId: "123456789012"
  subnetIds:
    - subnet-0123456789abcdef0
    - subnet-abcdef01234567890
  nodeRole:
    create: true
  nodeGroup:
    name: standard-workers
    capacityType: ON_DEMAND
    instanceTypes:
      - m7i.large
    scaling:
      minSize: 1
      desiredSize: 1
      maxSize: 3
    labels:
      hops.ops.com.ai/runtime: standard
```

### Stage 2: Growing

Add labels, taints, update behavior, and explicit instance types when a workload should target this pool intentionally.

Managed node groups use an Auto Scaling group with `minSize`, `desiredSize`, and `maxSize`. In this v1 package, `desiredSize` is Crossplane-owned through `spec.forProvider.scalingConfig`. Do not let another controller mutate desired capacity unless you deliberately change ownership semantics in a follow-up. A pool with `minSize: 0` and `desiredSize: 0` saves cost, but pods will stay pending unless an external scaler raises the node group desired size.

### Stage 3: Enterprise Scale

Use a launch template when the runtime pool needs controlled host configuration. For `agent-kata`, the intended first lane uses C8i, M8i, and R8i families, nested virtualization, IMDSv2, stable labels, and a hard taint:

```yaml
nodeGroup:
  name: agent-kata
  instanceTypes:
    - c8i.2xlarge
    - m8i.2xlarge
    - r8i.2xlarge
  scaling:
    minSize: 1
    desiredSize: 1
    maxSize: 3
  labels:
    hops.ops.com.ai/runtime: agent-kata
    hops.ops.com.ai/kvm: "true"
    hops.ops.com.ai/runtime-class: kata-qemu
  taints:
    - key: hops.ops.com.ai/agent-runtime
      value: kata
      effect: NO_SCHEDULE
launchTemplate:
  enabled: true
  kata:
    bootstrapMode: al2023UserData
    runtimeClasses:
      - kata-qemu
    smokeTestRequired: true
  cpuOptions:
    nestedVirtualization: enabled
  metadataOptions:
    httpEndpoint: enabled
    httpTokens: required
    httpPutResponseHopLimit: 2
```

Launch-template constraints are enforced in both the XRD schema and render logic:

- If `launchTemplate.instanceType` is set, do not set `nodeGroup.instanceTypes`.
- If `launchTemplate.enabled` is true, do not set `nodeGroup.diskSize` or `nodeGroup.remoteAccess`.
- If `launchTemplate.imageId` is set, do not set `nodeGroup.amiType`, `nodeGroup.releaseVersion`, or `nodeGroup.version`.
- If custom security groups are supplied in the launch template, the caller must preserve node and control-plane connectivity.
- If a custom AMI is supplied, its user data must fully bootstrap the EKS node.

Do not mark Kata-backed templates production-ready until the live smoke task proves node creation, `/dev/kvm`, RuntimeClass scheduling, and Kata pod readiness.

### Stage 4: Import Existing

Use `managementPolicies` without `Delete` and set external names or ARNs to observe existing AWS resources:

```yaml
apiVersion: aws.hops.ops.com.ai/v1alpha1
kind: EKSNodeGroup
metadata:
  name: imported-agent-kata
  namespace: platform
spec:
  managementPolicies:
    - Observe
    - LateInitialize
  cluster:
    name: pat-local
    type: external
  region: us-east-1
  accountId: "123456789012"
  subnetIds:
    - subnet-0123456789abcdef0
  nodeRole:
    create: false
    arn: arn:aws:iam::123456789012:role/pat-local-agent-kata-node
    externalName: pat-local-agent-kata-node
  nodeGroup:
    name: agent-kata
    externalName: agent-kata
    scaling:
      minSize: 1
      desiredSize: 1
      maxSize: 3
  launchTemplate:
    enabled: true
    externalName: lt-0123456789abcdef0
    version: "1"
```

`nodeGroup.externalName` is the node group name only: the provider prefixes
the cluster name itself.

#### Observe only, with zero planned change

To prove an existing node group matches before managing it, import with
`managementPolicies: ["Observe"]` and state what is in AWS today:

- `nodeRole.forProvider`, `nodeGroup.forProvider`, `launchTemplate.forProvider`:
  each key replaces the whole value the composition writes for that key, or
  adds one it does not write. `forProvider.tags` is the complete tag map of
  that one resource: it replaces `Name`, the `hops.ops.com.ai/*` tags and
  `spec.tags`. Use `tags: {}` for a resource with no tags. Leave `forProvider`
  out to keep the composition's values.
- A launch template also tags the instances and volumes it launches:
  `launchTemplate.forProvider.tagSpecifications` is that complete list (`[]`
  for none).
- Node role policies: with `nodeRole.create: false` the role's policies belong
  to whoever owns the role (a node role is often shared by several node
  groups), so no attachment is rendered, imported or compared. With
  `nodeRole.create: true` and `nodeRole.externalName`, this node group owns
  the attachments: they are made to the role's name in AWS and carry the
  external name `<role name>/<policy ARN>`, so an import finds them. The set
  is `AmazonEKSWorkerNodePolicy`, `AmazonEC2ContainerRegistryPullOnly`,
  optionally `AmazonSSMManagedInstanceCore`, and `nodeRole.extraPolicyArns`.

```yaml
spec:
  managementPolicies: ["Observe"]
  nodeRole:
    create: false
    arn: arn:aws:iam::123456789012:role/legacy-workers-NodeInstanceRole
    externalName: legacy-workers-NodeInstanceRole
    forProvider:
      tags:
        "aws:cloudformation:stack-name": eksctl-legacy-nodegroup-workers
  nodeGroup:
    name: workers
    externalName: workers
    forProvider:
      tags: {}
```

See `examples/eksnodegroups/import-observe.yaml`.

## Auto Mode Coexistence

`EKSNodeGroup` is a sibling capacity XR, not a replacement for Auto Mode. An `AutoEKSCluster` can keep running general platform and tenant workloads while one or more `EKSNodeGroup` claims provide explicit managed-node lanes for workloads that need host runtime control.

Keep scheduling lanes distinct:

- Use labels and taints on the managed node group.
- Require workloads to use matching node selectors or affinities and tolerations.
- Keep general workloads on Auto Mode unless they need this managed-node lane.

## Access Entries

This package does not render EKS `AccessEntry` resources for node IAM roles. Managed node groups should not need user-created access entries for their node role; EKS handles managed-node authentication through the cluster's supported authentication path. Add explicit access-entry support only after a live cluster-authentication mode proves it is required.

## AgentStack Runtime-Pool Handoff

AgentStack should consume `status.runtimePool`, not AWS provider internals. `EKSNodeGroup` creates and reports the intended capacity lane; AgentStack still owns:

- RuntimeClass rendering and admission behavior.
- Agent Sandbox installation.
- `/dev/kvm` verification.
- Kata smoke workloads.
- Template readiness gating.

## Status

Status is intentionally typed and small:

- `status.ready`: true only when all composed resources, including deletion-protection Usages, are ready.
- `status.nodeGroup`: observed node group name, ARN, AWS status, capacity type, and readiness.
- `status.nodeRole`: observed or direct node role name, ARN, and readiness.
- `status.launchTemplate`: enabled flag, observed name, ID, latest version, and readiness.
- `status.runtimePool`: bootstrap mode, runtime classes, smoke-test intent, selector labels, and taints for AgentStack.

The status does not expose full provider `atProvider` objects.

## Composed Resources

- `iam.aws.m.upbound.io/v1beta1 Role`: rendered when creating or importing a node role.
- `iam.aws.m.upbound.io/v1beta1 RolePolicyAttachment`: rendered after a created node role exists.
- `ec2.aws.m.upbound.io/v1beta1 LaunchTemplate`: rendered when `launchTemplate.enabled` is true.
- `eks.aws.m.upbound.io/v1beta1 NodeGroup`: rendered after the node role and optional launch template exist.
- `protection.crossplane.io/v1beta1 Usage`: rendered after dependencies are ready so deletion happens in a safe order.

Provider shape checks in `make test` verify the resolved namespaced CRDs expose the object and array fields this package renders, including `LaunchTemplate.cpuOptions.nestedVirtualization`, `NodeGroup.launchTemplate`, `NodeGroup.taint`, and `NodeGroup.scalingConfig`.

## Development

```bash
make render
make validate
make test
make build
```

`make render` and `make validate` run examples serially with `pipefail` so provider schema-generation errors cannot be hidden behind empty validation input. CI still validates the example matrix independently.

Live EKS smoke coverage is tracked separately by `tasks/eks-node-group-agent-kata-live-smoke`.

## License

Apache-2.0
