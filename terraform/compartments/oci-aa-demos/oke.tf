# OKE Cluster and Node Pool (currently idle with 0 worker nodes)

resource "oci_containerengine_cluster" "k8s_gabo_basic" {
  compartment_id     = var.compartment_ocid
  name               = "K8S_Gabo_Basic"
  kubernetes_version = "v1.34.2"
  vcn_id             = oci_core_vcn.oke_vcn.id
  type               = "BASIC_CLUSTER"

  freeform_tags = {
    OKEclusterName = "K8S_Gabo_Basic"
  }

  cluster_pod_network_options {
    cni_type = "OCI_VCN_IP_NATIVE"
  }

  endpoint_config {
    is_public_ip_enabled = true
    subnet_id            = oci_core_subnet.oke_api_endpoint_subnet.id
    nsg_ids              = []
  }

  options {
    service_lb_subnet_ids = [oci_core_subnet.oke_svclb_subnet.id]
    ip_families           = ["IPv4"]

    add_ons {
      is_kubernetes_dashboard_enabled = false
      is_tiller_enabled               = false
    }

    admission_controller_options {
      is_pod_security_policy_enabled = false
    }

    kubernetes_network_config {
      pods_cidr     = "10.244.0.0/16"
      services_cidr = "10.96.0.0/16"
    }

    persistent_volume_config {
      freeform_tags = {
        OKEclusterName = "K8S_Gabo_Basic"
      }
    }

    service_lb_config {
      freeform_tags = {
        OKEclusterName = "K8S_Gabo_Basic"
      }
    }
  }

  lifecycle {
    ignore_changes = [
      defined_tags["Oracle-Tags.CreatedBy"],
      defined_tags["Oracle-Tags.CreatedOn"],
      options[0].persistent_volume_config[0].defined_tags,
      options[0].service_lb_config[0].defined_tags,
    ]
  }
}

resource "oci_containerengine_node_pool" "gabo_pool" {
  cluster_id         = oci_containerengine_cluster.k8s_gabo_basic.id
  compartment_id     = var.compartment_ocid
  name               = "GaboPool"
  kubernetes_version = "v1.34.1"
  node_shape         = "VM.Standard.E3.Flex"

  freeform_tags = {
    OKEnodePoolName = "pool1"
  }

  initial_node_labels {
    key   = "name"
    value = "K8S_Gabo_Basic"
  }

  node_shape_config {
    ocpus         = 1
    memory_in_gbs = 8
  }

  node_source_details {
    source_type             = "IMAGE"
    image_id                = "ocid1.image.oc1.iad.aaaaaaaa5nm77wrrpwfonri36r57ji6budyle52sagtckd2x7xe4nl6lioma"
    boot_volume_size_in_gbs = 50
  }

  node_config_details {
    size = 0

    freeform_tags = {
      OKEnodePoolName = "pool1"
    }

    node_pool_pod_network_option_details {
      cni_type          = "OCI_VCN_IP_NATIVE"
      max_pods_per_node = 31
      pod_subnet_ids    = [oci_core_subnet.oke_node_subnet.id]
    }

    placement_configs {
      availability_domain = "pqaa:US-ASHBURN-AD-1"
      subnet_id           = oci_core_subnet.oke_node_subnet.id
    }
  }

  node_eviction_node_pool_settings {
    eviction_grace_duration              = "PT1H"
    is_force_action_after_grace_duration = false
    is_force_delete_after_grace_duration = false
  }

  lifecycle {
    ignore_changes = [
      defined_tags["Oracle-Tags.CreatedBy"],
      defined_tags["Oracle-Tags.CreatedOn"],
      node_config_details[0].defined_tags,
      ssh_public_key,
    ]
  }
}
