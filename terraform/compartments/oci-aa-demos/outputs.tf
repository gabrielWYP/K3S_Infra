output "demo_vcn_id" {
  description = "OCID of the primary demoVCN."
  value       = oci_core_vcn.demo_vcn.id
}

output "k3s_instance_id" {
  description = "OCID of GABO_VM_ARM (K3S host)."
  value       = oci_core_instance.gabo_vm_arm.id
}

output "kuma_instance_id" {
  description = "OCID of Kuma_Monitor_v2."
  value       = oci_core_instance.kuma_monitor_v2.id
}

output "free_lb_id" {
  description = "OCID of Free_LB_gabo."
  value       = oci_load_balancer_load_balancer.free_lb_gabo.id
}

output "nlb_wireguard_id" {
  description = "OCID of nlb-wireguard."
  value       = oci_network_load_balancer_network_load_balancer.nlb_wireguard.id
}

output "autonomous_db_id" {
  description = "OCID of Prueba_DB_Gabo."
  value       = oci_database_autonomous_database.prueba_db_gabo.id
}
