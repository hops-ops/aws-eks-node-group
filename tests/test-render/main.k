import models.ai.com.ops.hops.aws.v1alpha1 as awsv1alpha1
import models.io.upbound.dev.meta.v1alpha1 as metav1alpha1

_ready = [{type = "Ready", status = "True", reason = "Available"}]

_node_role_observed = {
    apiVersion = "iam.aws.m.upbound.io/v1beta1"
    kind = "Role"
    metadata = {
        name = "agent-kata-node"
        namespace = "platform"
        annotations = {
            "crossplane.io/composition-resource-name" = "node-role"
            "gotemplating.fn.crossplane.io/composition-resource-name" = "node-role"
            "crossplane.io/external-name" = "agent-kata-node"
        }
    }
    status = {
        conditions = _ready
        atProvider = {
            arn = "arn:aws:iam::123456789012:role/agent-kata-node"
            id = "agent-kata-node"
        }
    }
}

_standard_node_role_observed = {
    apiVersion = "iam.aws.m.upbound.io/v1beta1"
    kind = "Role"
    metadata = {
        name = "standard-workers-node"
        namespace = "platform"
        annotations = {
            "crossplane.io/composition-resource-name" = "node-role"
            "gotemplating.fn.crossplane.io/composition-resource-name" = "node-role"
            "crossplane.io/external-name" = "standard-workers-node"
        }
    }
    status = {
        conditions = _ready
        atProvider = {
            arn = "arn:aws:iam::123456789012:role/standard-workers-node"
            id = "standard-workers-node"
        }
    }
}

_launch_template_observed = {
    apiVersion = "ec2.aws.m.upbound.io/v1beta1"
    kind = "LaunchTemplate"
    metadata = {
        name = "agent-kata"
        namespace = "platform"
        annotations = {
            "crossplane.io/composition-resource-name" = "launch-template"
            "gotemplating.fn.crossplane.io/composition-resource-name" = "launch-template"
            "crossplane.io/external-name" = "lt-0123456789abcdef0"
        }
    }
    status = {
        conditions = _ready
        atProvider = {
            arn = "arn:aws:ec2:us-east-1:123456789012:launch-template/lt-0123456789abcdef0"
            id = "lt-0123456789abcdef0"
            name = "agent-kata"
            latestVersion = 3
        }
    }
}

_node_group_observed = {
    apiVersion = "eks.aws.m.upbound.io/v1beta1"
    kind = "NodeGroup"
    metadata = {
        name = "agent-kata"
        namespace = "platform"
        annotations = {
            "crossplane.io/composition-resource-name" = "node-group"
            "gotemplating.fn.crossplane.io/composition-resource-name" = "node-group"
            "crossplane.io/external-name" = "pat-local:agent-kata"
        }
    }
    status = {
        conditions = _ready
        atProvider = {
            arn = "arn:aws:eks:us-east-1:123456789012:nodegroup/pat-local/agent-kata/12345678-1234-1234-1234-123456789012"
            id = "pat-local:agent-kata"
            status = "ACTIVE"
            capacityType = "ON_DEMAND"
        }
    }
}

_worker_attachment_observed = {
    apiVersion = "iam.aws.m.upbound.io/v1beta1"
    kind = "RolePolicyAttachment"
    metadata = {
        name = "agent-kata-node-worker"
        namespace = "platform"
        annotations = {
            "crossplane.io/composition-resource-name" = "node-role-policy-worker"
            "gotemplating.fn.crossplane.io/composition-resource-name" = "node-role-policy-worker"
        }
    }
    status = {
        conditions = _ready
        atProvider = {
            id = "agent-kata-node/arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
            role = "agent-kata-node"
            policyArn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
        }
    }
}

_ecr_attachment_observed = {
    apiVersion = "iam.aws.m.upbound.io/v1beta1"
    kind = "RolePolicyAttachment"
    metadata = {
        name = "agent-kata-node-ecr-pull"
        namespace = "platform"
        annotations = {
            "crossplane.io/composition-resource-name" = "node-role-policy-ecr-pull"
            "gotemplating.fn.crossplane.io/composition-resource-name" = "node-role-policy-ecr-pull"
        }
    }
    status = {
        conditions = _ready
        atProvider = {
            id = "agent-kata-node/arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPullOnly"
            role = "agent-kata-node"
            policyArn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPullOnly"
        }
    }
}

_ssm_attachment_observed = {
    apiVersion = "iam.aws.m.upbound.io/v1beta1"
    kind = "RolePolicyAttachment"
    metadata = {
        name = "agent-kata-node-ssm"
        namespace = "platform"
        annotations = {
            "crossplane.io/composition-resource-name" = "node-role-policy-ssm"
            "gotemplating.fn.crossplane.io/composition-resource-name" = "node-role-policy-ssm"
        }
    }
    status = {
        conditions = _ready
        atProvider = {
            id = "agent-kata-node/arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
            role = "agent-kata-node"
            policyArn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
        }
    }
}

_usage_node_group_launch_template_observed = {
    apiVersion = "protection.crossplane.io/v1beta1"
    kind = "Usage"
    metadata = {
        name = "agent-kata-delete-node-group-before-launch-template"
        namespace = "platform"
        annotations = {
            "crossplane.io/composition-resource-name" = "usage-node-group-launch-template"
            "gotemplating.fn.crossplane.io/composition-resource-name" = "usage-node-group-launch-template"
        }
    }
    status.conditions = _ready
}

_usage_node_group_node_role_observed = {
    apiVersion = "protection.crossplane.io/v1beta1"
    kind = "Usage"
    metadata = {
        name = "agent-kata-delete-node-group-before-node-role"
        namespace = "platform"
        annotations = {
            "crossplane.io/composition-resource-name" = "usage-node-group-node-role"
            "gotemplating.fn.crossplane.io/composition-resource-name" = "usage-node-group-node-role"
        }
    }
    status.conditions = _ready
}

_usage_worker_attachment_node_role_observed = {
    apiVersion = "protection.crossplane.io/v1beta1"
    kind = "Usage"
    metadata = {
        name = "agent-kata-delete-agent-kata-node-worker-before-node-role"
        namespace = "platform"
        annotations = {
            "crossplane.io/composition-resource-name" = "usage-node-role-policy-worker-node-role"
            "gotemplating.fn.crossplane.io/composition-resource-name" = "usage-node-role-policy-worker-node-role"
        }
    }
    status.conditions = _ready
}

_usage_ecr_attachment_node_role_observed = {
    apiVersion = "protection.crossplane.io/v1beta1"
    kind = "Usage"
    metadata = {
        name = "agent-kata-delete-agent-kata-node-ecr-pull-before-node-role"
        namespace = "platform"
        annotations = {
            "crossplane.io/composition-resource-name" = "usage-node-role-policy-ecr-pull-node-role"
            "gotemplating.fn.crossplane.io/composition-resource-name" = "usage-node-role-policy-ecr-pull-node-role"
        }
    }
    status.conditions = _ready
}

_usage_ssm_attachment_node_role_observed = {
    apiVersion = "protection.crossplane.io/v1beta1"
    kind = "Usage"
    metadata = {
        name = "agent-kata-delete-agent-kata-node-ssm-before-node-role"
        namespace = "platform"
        annotations = {
            "crossplane.io/composition-resource-name" = "usage-node-role-policy-ssm-node-role"
            "gotemplating.fn.crossplane.io/composition-resource-name" = "usage-node-role-policy-ssm-node-role"
        }
    }
    status.conditions = _ready
}

_items = [
    metav1alpha1.CompositionTest {
        metadata.name = "renders-node-role-before-node-group"
        spec = {
            compositionPath = "apis/eksnodegroups/composition.yaml"
            xrdPath = "apis/eksnodegroups/definition.yaml"
            timeoutSeconds = 120
            validate = True
            xrPath = "examples/eksnodegroups/no-launch-template.yaml"
            assertResources = [
                {
                    apiVersion = "iam.aws.m.upbound.io/v1beta1"
                    kind = "Role"
                    metadata.name = "standard-workers-node"
                    spec.forProvider.tags = {
                        Name = "standard-workers-node"
                        Environment = "dev"
                        "hops.ops.com.ai/managed" = "true"
                        "hops.ops.com.ai/eksnodegroup" = "standard-workers"
                    }
                }
            ]
        }
    }
    metav1alpha1.CompositionTest {
        metadata.name = "renders-node-group-with-launch-template-disabled-fields"
        spec = {
            compositionPath = "apis/eksnodegroups/composition.yaml"
            xrdPath = "apis/eksnodegroups/definition.yaml"
            timeoutSeconds = 120
            validate = True
            xrPath = "examples/eksnodegroups/no-launch-template.yaml"
            observedResources = [_standard_node_role_observed]
            assertResources = [
                {
                    apiVersion = "eks.aws.m.upbound.io/v1beta1"
                    kind = "NodeGroup"
                    metadata.name = "standard-workers"
                    spec.forProvider = {
                        clusterName = "pat-local"
                        capacityType = "ON_DEMAND"
                        instanceTypes = ["m7i.large"]
                        scalingConfig = {
                            minSize = 1
                            desiredSize = 1
                            maxSize = 3
                        }
                        labels = {
                            "hops.ops.com.ai/runtime" = "standard"
                        }
                        updateConfig = {
                            maxUnavailable = 1
                        }
                    }
                }
            ]
        }
    }
    metav1alpha1.CompositionTest {
        metadata.name = "renders-agent-kata-launch-template"
        spec = {
            compositionPath = "apis/eksnodegroups/composition.yaml"
            xrdPath = "apis/eksnodegroups/definition.yaml"
            timeoutSeconds = 120
            validate = True
            xrPath = "examples/eksnodegroups/agent-kata.yaml"
            assertResources = [
                {
                    apiVersion = "ec2.aws.m.upbound.io/v1beta1"
                    kind = "LaunchTemplate"
                    metadata.name = "agent-kata"
                    spec.forProvider = {
                        region = "us-east-1"
                        cpuOptions = {
                            nestedVirtualization = "enabled"
                        }
                        metadataOptions = {
                            httpEndpoint = "enabled"
                            httpTokens = "required"
                            httpPutResponseHopLimit = 2
                        }
                        blockDeviceMappings = [
                            {
                                deviceName = "/dev/xvda"
                                ebs = {
                                    volumeSize = 100
                                    volumeType = "gp3"
                                    encrypted = "true"
                                    deleteOnTermination = "true"
                                }
                            }
                        ]
                    }
                }
            ]
        }
    }
    metav1alpha1.CompositionTest {
        metadata.name = "renders-node-group-after-role-and-launch-template-exist"
        spec = {
            compositionPath = "apis/eksnodegroups/composition.yaml"
            xrdPath = "apis/eksnodegroups/definition.yaml"
            timeoutSeconds = 120
            validate = True
            xrPath = "examples/eksnodegroups/agent-kata.yaml"
            observedResources = [_node_role_observed, _launch_template_observed]
            assertResources = [
                {
                    apiVersion = "eks.aws.m.upbound.io/v1beta1"
                    kind = "NodeGroup"
                    metadata.name = "agent-kata"
                    spec.forProvider = {
                        clusterName = "pat-local"
                        capacityType = "ON_DEMAND"
                        instanceTypes = ["c8i.2xlarge", "m8i.2xlarge", "r8i.2xlarge"]
                        launchTemplate = {
                            id = "lt-0123456789abcdef0"
                            version = "$Latest"
                        }
                        scalingConfig = {
                            minSize = 1
                            desiredSize = 1
                            maxSize = 3
                        }
                        labels = {
                            "hops.ops.com.ai/runtime" = "agent-kata"
                            "hops.ops.com.ai/kvm" = "true"
                            "hops.ops.com.ai/runtime-class" = "kata-qemu"
                        }
                        taint = [
                            {
                                key = "hops.ops.com.ai/agent-runtime"
                                value = "kata"
                                effect = "NO_SCHEDULE"
                            }
                        ]
                    }
                }
                {
                    apiVersion = "iam.aws.m.upbound.io/v1beta1"
                    kind = "RolePolicyAttachment"
                    metadata.name = "agent-kata-node-worker"
                    spec.forProvider = {
                        role = "agent-kata-node"
                        policyArn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
                    }
                }
            ]
        }
    }
    metav1alpha1.CompositionTest {
        metadata.name = "renders-usages-after-dependencies-ready"
        spec = {
            compositionPath = "apis/eksnodegroups/composition.yaml"
            xrdPath = "apis/eksnodegroups/definition.yaml"
            timeoutSeconds = 120
            validate = True
            xrPath = "examples/eksnodegroups/agent-kata.yaml"
            observedResources = [
                _node_role_observed
                _launch_template_observed
                _node_group_observed
                _worker_attachment_observed
                _ecr_attachment_observed
                _ssm_attachment_observed
            ]
            assertResources = [
                {
                    apiVersion = "protection.crossplane.io/v1beta1"
                    kind = "Usage"
                    metadata.name = "agent-kata-delete-node-group-before-launch-template"
                    spec = {
                        replayDeletion = True
                        of = {
                            apiVersion = "ec2.aws.m.upbound.io/v1beta1"
                            kind = "LaunchTemplate"
                            resourceRef.name = "agent-kata"
                        }
                        by = {
                            apiVersion = "eks.aws.m.upbound.io/v1beta1"
                            kind = "NodeGroup"
                            resourceRef.name = "agent-kata"
                        }
                    }
                }
                {
                    apiVersion = "protection.crossplane.io/v1beta1"
                    kind = "Usage"
                    metadata.name = "agent-kata-delete-node-group-before-node-role"
                }
                {
                    apiVersion = "protection.crossplane.io/v1beta1"
                    kind = "Usage"
                    metadata.name = "agent-kata-delete-agent-kata-node-worker-before-node-role"
                }
                {
                    apiVersion = "aws.hops.ops.com.ai/v1alpha1"
                    kind = "EKSNodeGroup"
                    metadata.name = "agent-kata"
                    status.ready = False
                }
            ]
        }
    }
    metav1alpha1.CompositionTest {
        metadata.name = "reports-ready-after-usages-ready"
        spec = {
            compositionPath = "apis/eksnodegroups/composition.yaml"
            xrdPath = "apis/eksnodegroups/definition.yaml"
            timeoutSeconds = 120
            validate = True
            xrPath = "examples/eksnodegroups/agent-kata.yaml"
            observedResources = [
                _node_role_observed
                _launch_template_observed
                _node_group_observed
                _worker_attachment_observed
                _ecr_attachment_observed
                _ssm_attachment_observed
                _usage_node_group_launch_template_observed
                _usage_node_group_node_role_observed
                _usage_worker_attachment_node_role_observed
                _usage_ecr_attachment_node_role_observed
                _usage_ssm_attachment_node_role_observed
            ]
            assertResources = [
                {
                    apiVersion = "aws.hops.ops.com.ai/v1alpha1"
                    kind = "EKSNodeGroup"
                    metadata.name = "agent-kata"
                    status = {
                        ready = True
                        nodeGroup = {
                            arn = "arn:aws:eks:us-east-1:123456789012:nodegroup/pat-local/agent-kata/12345678-1234-1234-1234-123456789012"
                            status = "ACTIVE"
                            ready = True
                        }
                        nodeRole = {
                            arn = "arn:aws:iam::123456789012:role/agent-kata-node"
                            ready = True
                        }
                        launchTemplate = {
                            enabled = True
                            id = "lt-0123456789abcdef0"
                            latestVersion = 3
                            ready = True
                        }
                        runtimePool = {
                            bootstrapMode = "al2023UserData"
                            runtimeClasses = ["kata-qemu"]
                            smokeTestRequired = True
                        }
                    }
                }
            ]
        }
    }
    metav1alpha1.CompositionTest {
        metadata.name = "renders-imported-role-and-launch-template"
        spec = {
            compositionPath = "apis/eksnodegroups/composition.yaml"
            xrdPath = "apis/eksnodegroups/definition.yaml"
            timeoutSeconds = 120
            validate = True
            xrPath = "examples/eksnodegroups/import.yaml"
            assertResources = [
                {
                    apiVersion = "iam.aws.m.upbound.io/v1beta1"
                    kind = "Role"
                    metadata = {
                        name = "imported-agent-kata-node"
                        annotations = {
                            "crossplane.io/external-name" = "pat-local-agent-kata-node"
                        }
                    }
                    spec.managementPolicies = ["Observe", "LateInitialize"]
                }
                {
                    apiVersion = "ec2.aws.m.upbound.io/v1beta1"
                    kind = "LaunchTemplate"
                    metadata = {
                        name = "agent-kata"
                        annotations = {
                            "crossplane.io/external-name" = "lt-0123456789abcdef0"
                        }
                    }
                    spec.managementPolicies = ["Observe", "LateInitialize"]
                }
            ]
        }
    }
    metav1alpha1.CompositionTest {
        metadata.name = "renders-import-with-direct-node-role-arn"
        spec = {
            compositionPath = "apis/eksnodegroups/composition.yaml"
            xrdPath = "apis/eksnodegroups/definition.yaml"
            timeoutSeconds = 120
            validate = True
            xrPath = "examples/eksnodegroups/import.yaml"
            observedResources = [_launch_template_observed]
            assertResources = [
                {
                    apiVersion = "eks.aws.m.upbound.io/v1beta1"
                    kind = "NodeGroup"
                    metadata = {
                        name = "agent-kata"
                        annotations = {
                            "crossplane.io/external-name" = "agent-kata"
                        }
                    }
                    spec.managementPolicies = ["Observe", "LateInitialize"]
                    spec.forProvider = {
                        nodeRoleArn = "arn:aws:iam::123456789012:role/pat-local-agent-kata-node"
                        launchTemplate = {
                            id = "lt-0123456789abcdef0"
                            version = "1"
                        }
                    }
                }
            ]
        }
    }
]

items = _items
