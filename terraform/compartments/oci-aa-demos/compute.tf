# Active Compute Instances and Block Storage in OCI-AA-DEMOS

resource "oci_core_instance" "gabo_vm_arm" {
  availability_domain = "pqaa:US-ASHBURN-AD-3"
  fault_domain        = "FAULT-DOMAIN-2"
  compartment_id      = var.compartment_ocid
  display_name        = "GABO_VM_ARM"
  shape               = "VM.Standard.A1.Flex"

  shape_config {
    ocpus         = 4
    memory_in_gbs = 24
  }

  create_vnic_details {
    subnet_id        = oci_core_subnet.private_subnet1.id
    private_ip       = "10.0.2.30"
    assign_public_ip = false
    nsg_ids          = [oci_core_network_security_group.nsg_so.id]
  }

  source_details {
    source_type = "image"
    source_id   = "ocid1.image.oc1.iad.aaaaaaaaz3iia6dyo7qkwbkp4crbk6unkjkwg572v553l3rsf4dvsp2teugq"
  }

  availability_config {
    recovery_action = "RESTORE_INSTANCE"
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes = [
      source_details,
      metadata,
      agent_config,
      launch_options,
      create_vnic_details,
      defined_tags["Oracle-Tags.CreatedBy"],
      defined_tags["Oracle-Tags.CreatedOn"],
    ]
  }
}

resource "oci_core_instance" "kuma_monitor_v2" {
  availability_domain = "pqaa:US-ASHBURN-AD-3"
  fault_domain        = "FAULT-DOMAIN-2"
  compartment_id      = var.compartment_ocid
  display_name        = "Kuma_Monitor_v2"
  shape               = "VM.Standard.E2.1.Micro"

  create_vnic_details {
    subnet_id        = oci_core_subnet.public_subnet1.id
    private_ip       = "10.0.1.239"
    assign_public_ip = true
    nsg_ids          = [oci_core_network_security_group.nsg_restrictivo.id]
  }

  source_details {
    source_type = "bootVolume"
    source_id   = "ocid1.bootvolume.oc1.iad.abuwcljt2r7qasfmfass326a3tzyqvbumdvp7aotjtql2gkceygw4q2idu4a"
  }

  availability_config {
    recovery_action = "RESTORE_INSTANCE"
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes = [
      source_details,
      metadata,
      agent_config,
      launch_options,
      create_vnic_details,
      defined_tags["Oracle-Tags.CreatedBy"],
      defined_tags["Oracle-Tags.CreatedOn"],
    ]
  }
}

resource "oci_core_volume" "bv_gabo_free" {
  availability_domain  = "pqaa:US-ASHBURN-AD-3"
  compartment_id       = var.compartment_ocid
  display_name         = "BV_Gabo_Free"
  size_in_gbs          = 106
  vpus_per_gb          = 10
  is_auto_tune_enabled = false

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_volume_attachment" "bv_gabo_free_attachment" {
  attachment_type = "paravirtualized"
  instance_id     = oci_core_instance.gabo_vm_arm.id
  volume_id       = oci_core_volume.bv_gabo_free.id
  display_name    = "volumeattachment20260111165212"
  device          = "/dev/oracleoci/oraclevdb"

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [is_pv_encryption_in_transit_enabled]
  }
}
