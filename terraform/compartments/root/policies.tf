# Tenancy-level IAM policies (excluding OCI-managed "Tenant Admin Policy")

resource "oci_identity_policy" "billing_read" {
  compartment_id = var.tenancy_ocid
  name           = "billing-read"
  description    = "Allow to see billing resources"
  statements = [
    "Allow group Development/billing-admins to read usage-reports in tenancy",
    "Allow group Development/billing-admins to read subscriptions in tenancy",
  ]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_identity_policy" "demo_condition" {
  compartment_id = var.tenancy_ocid
  name           = "Demo-Condition"
  description    = "Demo-Condition on VNC"
  statements = [
    "Allow group 'Production/NetworkAdmin' to manage virtual-network-family in tenancy where target.compartment.id != '${oci_identity_compartment.dev.id}'",
  ]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_identity_policy" "k8s_pvcs" {
  compartment_id = var.tenancy_ocid
  name           = "K8s-PVCs"
  description    = "Allow PVC to use BV"
  statements = [
    "Allow any-user to manage volumes in tenancy where request.principal.type = 'cluster'",
    "Allow any-user to manage volume-attachments in tenancy where request.principal.type = 'cluster'",
  ]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_identity_policy" "k8s_autoscaler_policy" {
  compartment_id = var.tenancy_ocid
  name           = "K8S_AutoScaler_Policy"
  description    = "Policy for K8S Autoscaler"
  statements = [
    "Allow dynamic-group K8S-AutoScalerDG to manage cluster-node-pools in compartment OCI-AA-DEMOS",
    "Allow dynamic-group K8S-AutoScalerDG to manage instance-family in compartment OCI-AA-DEMOS",
    "Allow dynamic-group K8S-AutoScalerDG to use subnets in compartment OCI-AA-DEMOS",
    "Allow dynamic-group K8S-AutoScalerDG to read virtual-network-family in compartment OCI-AA-DEMOS",
    "Allow dynamic-group K8S-AutoScalerDG to use vnics in compartment OCI-AA-DEMOS",
    "Allow dynamic-group K8S-AutoScalerDG to inspect compartments in compartment OCI-AA-DEMOS",
  ]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_identity_policy" "policy_ds" {
  compartment_id = var.tenancy_ocid
  name           = "Policy_DS"
  description    = "OCI Policies for Data Science Usage"
  statements = [
    "allow service datascience to use virtual-network-family in tenancy",
    "allow dynamic-group DG_OCI_DATA_SCIENCE to manage data-science-family in tenancy",
  ]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_identity_policy" "policy_fn" {
  compartment_id = var.tenancy_ocid
  name           = "Policy_FN"
  description    = "FN POlicy based"
  statements = [
    "Allow dynamic-group FN_DG to manage nosql-tables in tenancy",
  ]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_identity_policy" "politica_acceso_vm_objs" {
  compartment_id = var.tenancy_ocid
  name           = "Politica_Acceso_VM_OBJS"
  description    = "Politica de Acceso de la VM al OBJS"
  statements = [
    "Allow dynamic-group 'Default'/'DG_VM_OBJS' to read buckets in tenancy",
    "Allow dynamic-group 'Default'/'DG_VM_OBJS' to read objects in tenancy",
  ]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_identity_policy" "politica_non_moving" {
  compartment_id = var.tenancy_ocid
  name           = "Politica_Non_Moving"
  description    = "dab"
  statements = [
    "Allow dynamic-group Default/DR_Instancias to use instance-agent-command-execution-family in tenancy",
    "Allow dynamic-group Default/DR_Instancias to use instance-agent-command-family in tenancy",
    "Allow dynamic-group Default/DR_Instancias to manage objects in tenancy",
  ]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_identity_policy" "politica_apigw" {
  compartment_id = var.tenancy_ocid
  name           = "PoliticaAPIGW"
  description    = "Politica para ayudar al APIGW"
  statements = [
    "ALLOW any-user to use functions-family in compartment OCI-AA-DEMOS where ALL {request.principal.type= 'ApiGateway', request.resource.compartment.id ='${oci_identity_compartment.oci_aa_demos.id}'}",
  ]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_identity_policy" "politicas_dr" {
  compartment_id = var.tenancy_ocid
  name           = "Politicas"
  description    = "Nose"
  statements = [
    "allow dynamic-group 'Default'/'otro_dinamic_group' to manage disaster-recovery-family in tenancy",
    "allow dynamic-group 'Default'/'otro_dinamic_group' to manage instance-family in tenancy",
    "allow dynamic-group 'Default'/'otro_dinamic_group' to manage volume-family in tenancy",
    "allow dynamic-group 'Default'/'otro_dinamic_group' to manage virtual-network-family in tenancy",
  ]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_identity_policy" "vnpa_tenancy_policy" {
  compartment_id = var.tenancy_ocid
  name           = "VNPA-Tenancy-Policy"
  description    = "VNPA-Exec-Policy description"
  statements = [
    "allow any-user to inspect compartments in tenancy where all { request.principal.type = 'vnpa-service' }",
    "allow any-user to read instances in tenancy where all { request.principal.type = 'vnpa-service' }",
    "allow any-user to read virtual-network-family in tenancy where all { request.principal.type = 'vnpa-service' }",
    "allow any-user to read load-balancers in tenancy where all { request.principal.type = 'vnpa-service' }",
    "allow any-user to read network-security-group in tenancy where all { request.principal.type = 'vnpa-service' }",
  ]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}
