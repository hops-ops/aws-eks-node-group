import models.io.upbound.dev.meta.v1alpha1 as metav1alpha1

_items = [
    metav1alpha1.CompositionTest {
        metadata.name = "eks-node-group-scaffold-no-launch-template"
        spec = {
            compositionPath = "apis/eksnodegroups/composition.yaml"
            xrPath = "examples/eksnodegroups/no-launch-template.yaml"
            xrdPath = "apis/eksnodegroups/definition.yaml"
            timeoutSeconds = 120
            validate = True
            assertResources = []
        }
    }
    metav1alpha1.CompositionTest {
        metadata.name = "eks-node-group-scaffold-agent-kata"
        spec = {
            compositionPath = "apis/eksnodegroups/composition.yaml"
            xrPath = "examples/eksnodegroups/agent-kata.yaml"
            xrdPath = "apis/eksnodegroups/definition.yaml"
            timeoutSeconds = 120
            validate = True
            assertResources = []
        }
    }
]

items = _items
