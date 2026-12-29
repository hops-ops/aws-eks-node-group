import crypto
import models.io.upbound.dev.meta.v1alpha1 as metav1alpha1

# Importing an existing managed node group with managementPolicies ["Observe"]
# must plan no change:
#   - every RolePolicyAttachment carries the external name the provider
#     identifies it by, <role name in AWS>/<policy ARN>;
#   - nodeRole.forProvider, nodeGroup.forProvider and
#     launchTemplate.forProvider replace what the composition writes, key by
#     key (tags: the whole tag map of that one resource).
#
# assertResources compares maps as subsets, so every exact tag map is
# asserted together with its size: "(length(tags))".

_iam = "iam.aws.m.upbound.io/v1beta1"
_role_arn = "arn:aws:iam::123456789012:role/eksctl-legacy-nodegroup-NodeInstanceRole-1A2B3C"
_role_aws_name = "eksctl-legacy-nodegroup-NodeInstanceRole-1A2B3C"

# Tag keys and values YAML would read as something else if written unquoted.
_odd_tags = {
    "aws:cloudformation:stack-name" = "eksctl-prod/cluster: 1"
    "team/owner" = "platform team"
    "cost center" = "123"
    "enabled" = "true"
    "empty" = ""
    "null" = "null"
    "version" = "1.30"
    "note" = "a: b #c, {d} [e] 'f' \"g\""
    "yes" = "no"
}

_stamped = lambda name: str -> {str:str} {
    {
        Name = name
        team = "platform"
        "hops.ops.com.ai/managed" = "true"
        "hops.ops.com.ai/eksnodegroup" = "workers"
    }
}

_test = lambda name: str, overrides: {str:}, observed: [any], assertions: [any] -> any {
    metav1alpha1.CompositionTest {
        metadata.name = name
        spec = {
            compositionPath = "apis/eksnodegroups/composition.yaml"
            xrdPath = "apis/eksnodegroups/definition.yaml"
            timeoutSeconds = 120
            validate = False
            xr = {
                apiVersion = "aws.hops.ops.com.ai/v1alpha1"
                kind = "EKSNodeGroup"
                metadata = {name = "workers", namespace = "platform"}
                spec = {
                    cluster = {name = "legacy", type = "external"}
                    region = "us-east-1"
                    accountId = "123456789012"
                    subnetIds = ["subnet-0123456789abcdef0"]
                    tags = {team = "platform"}
                } | overrides
            }
            observedResources = observed
            assertResources = assertions
        }
    }
}

_node_group = {
    name = "workers"
    scaling = {minSize = 1, desiredSize = 2, maxSize = 3}
}

_attachment = lambda name: str, role: str, policyArn: str -> any {
    {
        apiVersion = _iam
        kind = "RolePolicyAttachment"
        metadata = {
            name = name
            annotations = {"crossplane.io/external-name" = "${role}/${policyArn}"}
        }
        spec = {
            managementPolicies = ["Observe"]
            forProvider = {role = role, policyArn = policyArn}
        }
    }
}

_customer_policy = "arn:aws:iam::123456789012:policy/teams/platform/NodeExtras"
_gov_policy = "arn:aws-us-gov:iam::123456789012:policy/NodeExtras"

# The launch template is observed in the XR's namespace.
_launch_template_observed = {
    apiVersion = "ec2.aws.m.upbound.io/v1beta1"
    kind = "LaunchTemplate"
    metadata = {
        name = "workers"
        namespace = "platform"
        annotations = {
            "crossplane.io/composition-resource-name" = "launch-template"
            "crossplane.io/external-name" = "lt-0123456789abcdef0"
        }
    }
    status = {
        conditions = [{type = "Ready", status = "True", reason = "Available"}]
        atProvider = {id = "lt-0123456789abcdef0", name = "workers", latestVersion = 3}
    }
}

_items = [
    # An adopted role keeps its name in AWS: its attachments are made to that
    # role and found by that name. Managed policy, customer managed policy with
    # a path, and a policy in another partition.
    _test("import-attachment-external-names-adopted-role", {
        managementPolicies = ["Observe"]
        nodeRole = {
            arn = _role_arn
            externalName = _role_aws_name
            ssm.enabled = True
            extraPolicyArns = [_customer_policy, _gov_policy]
        }
        nodeGroup = _node_group
    }, [], [
        _attachment("workers-node-worker", _role_aws_name, "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy")
        _attachment("workers-node-ecr-pull", _role_aws_name, "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPullOnly")
        _attachment("workers-node-ssm", _role_aws_name, "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore")
        _attachment("workers-node-extra-" + crypto.sha256(_customer_policy)[:8], _role_aws_name, _customer_policy)
        _attachment("workers-node-extra-" + crypto.sha256(_gov_policy)[:8], _role_aws_name, _gov_policy)
    ])

    # Without an external name the role is named after the managed resource.
    _test("attachment-external-names-created-role", {
        managementPolicies = ["Observe"]
        nodeRole = {arn = "arn:aws:iam::123456789012:role/legacy-workers", name = "legacy-workers"}
        nodeGroup = _node_group
    }, [], [
        _attachment("legacy-workers-worker", "legacy-workers", "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy")
    ])

    # nodeRole.create false: the role's policies belong to whoever owns the
    # role. The role is observed; no attachment is rendered.
    _test("import-create-false-renders-no-attachments", {
        managementPolicies = ["Observe"]
        nodeRole = {create = False, arn = _role_arn, externalName = _role_aws_name}
        nodeGroup = _node_group
    }, [], [
        {
            apiVersion = _iam
            kind = "Role"
            metadata = {
                name = "workers-node"
                annotations = {"crossplane.io/external-name" = _role_aws_name}
            }
        }
        {
            apiVersion = "aws.hops.ops.com.ai/v1alpha1"
            kind = "EKSNodeGroup"
            metadata = {name = "workers", namespace = "platform"}
            spec.crossplane = {
                "(length(resourceRefs[?kind == 'RolePolicyAttachment']))" = 0
                "(length(resourceRefs[?kind == 'Role']))" = 1
            }
        }
    ])

    # forProvider.tags is the whole tag map of that one resource: nothing the
    # composition stamps survives, and odd strings arrive intact.
    _test("import-tags-replace-stamped-tags", {
        managementPolicies = ["Observe"]
        nodeRole = {
            create = False
            arn = _role_arn
            externalName = _role_aws_name
            forProvider.tags = _odd_tags
        }
        nodeGroup = _node_group | {externalName = "workers", forProvider.tags = {}}
    }, [], [
        {
            apiVersion = _iam
            kind = "Role"
            metadata.name = "workers-node"
            spec.forProvider = {
                tags = _odd_tags
                "(length(tags))" = len(_odd_tags)
            }
        }
        {
            apiVersion = "eks.aws.m.upbound.io/v1beta1"
            kind = "NodeGroup"
            metadata = {
                name = "workers"
                annotations = {"crossplane.io/external-name" = "workers"}
            }
            spec.forProvider = {
                "(length(tags))" = 0
            }
        }
    ])

    # The launch template has its own tags and the tags it gives instances and
    # volumes: both are stated, the node group's are left alone.
    _test("import-launch-template-tags", {
        managementPolicies = ["Observe"]
        nodeRole = {create = False, arn = _role_arn}
        nodeGroup = _node_group
        launchTemplate = {
            enabled = True
            externalName = "lt-0123456789abcdef0"
            forProvider = {
                tags = {Owner = "data"}
                tagSpecifications = [
                    {resourceType = "instance", tags = _odd_tags}
                ]
            }
        }
    }, [_launch_template_observed], [
        {
            apiVersion = "ec2.aws.m.upbound.io/v1beta1"
            kind = "LaunchTemplate"
            metadata = {
                name = "workers"
                annotations = {"crossplane.io/external-name" = "lt-0123456789abcdef0"}
            }
            spec.forProvider = {
                tags = {Owner = "data"}
                "(length(tags))" = 1
                "(length(tagSpecifications))" = 1
                tagSpecifications = [
                    {
                        resourceType = "instance"
                        tags = _odd_tags
                        "(length(tags))" = len(_odd_tags)
                    }
                ]
            }
        }
        {
            apiVersion = "eks.aws.m.upbound.io/v1beta1"
            kind = "NodeGroup"
            metadata.name = "workers"
            spec.forProvider = {
                launchTemplate = {id = "lt-0123456789abcdef0"}
                tags = _stamped("workers")
                "(length(tags))" = 4
            }
        }
    ])

    # A launch template that tags nothing.
    _test("import-launch-template-no-tags", {
        managementPolicies = ["Observe"]
        nodeRole = {create = False, arn = _role_arn}
        nodeGroup = _node_group
        launchTemplate = {
            enabled = True
            externalName = "lt-0123456789abcdef0"
            forProvider = {tags = {}, tagSpecifications = []}
        }
    }, [], [
        {
            apiVersion = "ec2.aws.m.upbound.io/v1beta1"
            kind = "LaunchTemplate"
            metadata.name = "workers"
            spec.forProvider = {
                "(length(tags))" = 0
                "(length(tagSpecifications))" = 0
            }
        }
    ])

    # No forProvider: exactly the tags the composition has always written.
    _test("tags-absent-unchanged", {
        nodeRole = {arn = _role_arn}
        nodeGroup = _node_group
        launchTemplate.enabled = True
    }, [_launch_template_observed], [
        {
            apiVersion = _iam
            kind = "Role"
            metadata.name = "workers-node"
            spec.forProvider = {
                tags = _stamped("workers-node")
                "(length(tags))" = 4
            }
        }
        {
            apiVersion = "eks.aws.m.upbound.io/v1beta1"
            kind = "NodeGroup"
            metadata.name = "workers"
            spec.forProvider = {
                tags = _stamped("workers")
                "(length(tags))" = 4
            }
        }
        {
            apiVersion = "ec2.aws.m.upbound.io/v1beta1"
            kind = "LaunchTemplate"
            metadata.name = "workers"
            spec.forProvider = {
                tags = _stamped("workers")
                "(length(tags))" = 4
                "(length(tagSpecifications))" = 2
                tagSpecifications = [
                    {resourceType = "instance", tags = _stamped("workers"), "(length(tags))" = 4}
                    {resourceType = "volume", tags = _stamped("workers"), "(length(tags))" = 4}
                ]
            }
        }
    ])

    # Any other forProvider key replaces the composition's value too, or adds
    # one the composition does not write.
    _test("import-forprovider-replaces-fixed-values", {
        managementPolicies = ["Observe"]
        nodeRole = {
            create = False
            arn = _role_arn
            externalName = _role_aws_name
            forProvider = {
                assumeRolePolicy = """{"Version":"2012-10-17","Statement":[]}"""
                path = "/eks/"
            }
        }
        nodeGroup = _node_group | {
            forProvider = {
                version = "1.30"
                scalingConfig = {minSize = 0, desiredSize = 5, maxSize = 9}
                launchTemplate = {name = "eksctl-legacy-nodegroup-workers", version = "4"}
            }
        }
    }, [], [
        {
            apiVersion = _iam
            kind = "Role"
            metadata.name = "workers-node"
            spec.forProvider = {
                assumeRolePolicy = """{"Version":"2012-10-17","Statement":[]}"""
                path = "/eks/"
            }
        }
        {
            apiVersion = "eks.aws.m.upbound.io/v1beta1"
            kind = "NodeGroup"
            metadata.name = "workers"
            spec.forProvider = {
                version = "1.30"
                scalingConfig = {minSize = 0, desiredSize = 5, maxSize = 9}
                launchTemplate = {name = "eksctl-legacy-nodegroup-workers", version = "4"}
            }
        }
    ])
]

items = _items
