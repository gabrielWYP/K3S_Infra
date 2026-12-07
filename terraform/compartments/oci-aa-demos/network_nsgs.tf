# Network Security Groups and security rules for demoVCN (OCI-AA-DEMOS)

resource "oci_core_network_security_group" "nsg_nlb_wireguard" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.demo_vcn.id
  display_name   = "nsg-nlb-wireguard"

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_network_security_group" "nsg_lb" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.demo_vcn.id
  display_name   = "NSG_LB"

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_network_security_group" "nsg_restrictivo" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.demo_vcn.id
  display_name   = "NSG-RESTRICTIVO (SSH y PING)"

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_network_security_group" "nsg_so" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.demo_vcn.id
  display_name   = "NSG-SO"

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_network_security_group" "nsg_ig_quick_action" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.demo_vcn.id
  display_name   = "ig-quick-action-NSG"

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

locals {
  demo_vcn_nsg_rules = {
    "nsg_nlb_wireguard_8d4935"   = { nsg = "nsg_nlb_wireguard", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaarwzss7weaqxbb5v4qlluqwb7a7ihxjcvaqbgsczawuvuxi3omlwa", rule_id = "8D4935", dir = "INGRESS", proto = "17", src = "0.0.0.0/0", udp_min = 51820, udp_max = 51820, desc = "WireGuard from internet" }
    "nsg_nlb_wireguard_899a68"   = { nsg = "nsg_nlb_wireguard", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaarwzss7weaqxbb5v4qlluqwb7a7ihxjcvaqbgsczawuvuxi3omlwa", rule_id = "899A68", dir = "EGRESS", proto = "17", dst = "10.0.2.30/32", udp_min = 51820, udp_max = 51820, desc = "WireGuard to gateway VM" }
    "nsg_nlb_wireguard_29d8c1"   = { nsg = "nsg_nlb_wireguard", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaarwzss7weaqxbb5v4qlluqwb7a7ihxjcvaqbgsczawuvuxi3omlwa", rule_id = "29D8C1", dir = "EGRESS", proto = "6", dst = "10.0.2.30/32", tcp_min = 22, tcp_max = 22, desc = "Health check TCP 22" }
    "nsg_lb_0b3f8b"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "0B3F8B", dir = "INGRESS", proto = "6", src = "173.245.48.0/20", tcp_min = 80, tcp_max = 80, desc = "CF 1" }
    "nsg_lb_0e7254"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "0E7254", dir = "INGRESS", proto = "6", src = "173.245.48.0/20", tcp_min = 443, tcp_max = 443, desc = "CF 1" }
    "nsg_lb_f4223c"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "F4223C", dir = "INGRESS", proto = "6", src = "173.245.48.0/20", tcp_min = 8000, tcp_max = 8000, desc = "CF 1" }
    "nsg_lb_593422"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "593422", dir = "INGRESS", proto = "6", src = "103.21.244.0/22", tcp_min = 80, tcp_max = 80, desc = "CF2" }
    "nsg_lb_915bfa"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "915BFA", dir = "INGRESS", proto = "6", src = "103.21.244.0/22", tcp_min = 443, tcp_max = 443, desc = "CF2" }
    "nsg_lb_2e243f"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "2E243F", dir = "INGRESS", proto = "6", src = "103.21.244.0/22", tcp_min = 8000, tcp_max = 8000, desc = "CF2" }
    "nsg_lb_fb366b"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "FB366B", dir = "INGRESS", proto = "6", src = "103.22.200.0/22", tcp_min = 80, tcp_max = 80, desc = "CF3" }
    "nsg_lb_f03343"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "F03343", dir = "INGRESS", proto = "6", src = "103.22.200.0/22", tcp_min = 443, tcp_max = 443, desc = "CF3" }
    "nsg_lb_942b5c"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "942B5C", dir = "INGRESS", proto = "6", src = "103.22.200.0/22", tcp_min = 8000, tcp_max = 8000, desc = "CF3" }
    "nsg_lb_18a59f"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "18A59F", dir = "INGRESS", proto = "6", src = "103.31.4.0/22", tcp_min = 80, tcp_max = 80, desc = "CF4" }
    "nsg_lb_810a15"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "810A15", dir = "INGRESS", proto = "6", src = "103.31.4.0/22", tcp_min = 443, tcp_max = 443, desc = "CF4" }
    "nsg_lb_1fa3e6"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "1FA3E6", dir = "INGRESS", proto = "6", src = "103.31.4.0/22", tcp_min = 8000, tcp_max = 8000, desc = "CF4" }
    "nsg_lb_7144a9"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "7144A9", dir = "INGRESS", proto = "6", src = "141.101.64.0/18", tcp_min = 80, tcp_max = 80, desc = "CF5" }
    "nsg_lb_5e9511"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "5E9511", dir = "INGRESS", proto = "6", src = "141.101.64.0/18", tcp_min = 443, tcp_max = 443, desc = "CF5" }
    "nsg_lb_7af337"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "7AF337", dir = "INGRESS", proto = "6", src = "141.101.64.0/18", tcp_min = 8000, tcp_max = 8000, desc = "CF5" }
    "nsg_lb_d301eb"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "D301EB", dir = "INGRESS", proto = "6", src = "108.162.192.0/18", tcp_min = 80, tcp_max = 80, desc = "CF6" }
    "nsg_lb_0f0d2e"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "0F0D2E", dir = "INGRESS", proto = "6", src = "108.162.192.0/18", tcp_min = 443, tcp_max = 443, desc = "CF6" }
    "nsg_lb_3dcdec"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "3DCDEC", dir = "INGRESS", proto = "6", src = "108.162.192.0/18", tcp_min = 8000, tcp_max = 8000, desc = "CF6" }
    "nsg_lb_288d4d"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "288D4D", dir = "INGRESS", proto = "6", src = "190.93.240.0/20", tcp_min = 80, tcp_max = 80, desc = "CF6" }
    "nsg_lb_c716ca"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "C716CA", dir = "INGRESS", proto = "6", src = "190.93.240.0/20", tcp_min = 443, tcp_max = 443, desc = "CF6" }
    "nsg_lb_a175db"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "A175DB", dir = "INGRESS", proto = "6", src = "190.93.240.0/20", tcp_min = 8000, tcp_max = 8000, desc = "CF6" }
    "nsg_lb_e40715"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "E40715", dir = "INGRESS", proto = "6", src = "188.114.96.0/20", tcp_min = 80, tcp_max = 80, desc = "CF7" }
    "nsg_lb_240365"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "240365", dir = "INGRESS", proto = "6", src = "188.114.96.0/20", tcp_min = 443, tcp_max = 443, desc = "CF7" }
    "nsg_lb_0a6a57"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "0A6A57", dir = "INGRESS", proto = "6", src = "188.114.96.0/20", tcp_min = 8000, tcp_max = 8000, desc = "CF7" }
    "nsg_lb_4d60fb"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "4D60FB", dir = "INGRESS", proto = "6", src = "197.234.240.0/22", tcp_min = 80, tcp_max = 80, desc = "Cf8" }
    "nsg_lb_b29f41"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "B29F41", dir = "INGRESS", proto = "6", src = "197.234.240.0/22", tcp_min = 443, tcp_max = 443, desc = "Cf8" }
    "nsg_lb_8a2569"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "8A2569", dir = "INGRESS", proto = "6", src = "197.234.240.0/22", tcp_min = 8000, tcp_max = 8000, desc = "Cf8" }
    "nsg_lb_a4db76"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "A4DB76", dir = "INGRESS", proto = "6", src = "198.41.128.0/17", tcp_min = 80, tcp_max = 80, desc = "CF9" }
    "nsg_lb_4aafd1"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "4AAFD1", dir = "INGRESS", proto = "6", src = "198.41.128.0/17", tcp_min = 443, tcp_max = 443, desc = "CF9" }
    "nsg_lb_9016ac"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "9016AC", dir = "INGRESS", proto = "6", src = "198.41.128.0/17", tcp_min = 8000, tcp_max = 8000, desc = "CF9" }
    "nsg_lb_75ba7b"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "75BA7B", dir = "INGRESS", proto = "6", src = "162.158.0.0/15", tcp_min = 80, tcp_max = 80, desc = "CF11" }
    "nsg_lb_90c9f0"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "90C9F0", dir = "INGRESS", proto = "6", src = "162.158.0.0/15", tcp_min = 443, tcp_max = 443, desc = "CF11" }
    "nsg_lb_4ef43f"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "4EF43F", dir = "INGRESS", proto = "6", src = "162.158.0.0/15", tcp_min = 8000, tcp_max = 8000, desc = "CF11" }
    "nsg_lb_f590ad"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "F590AD", dir = "INGRESS", proto = "6", src = "104.16.0.0/13", tcp_min = 80, tcp_max = 80, desc = "CF10" }
    "nsg_lb_cd8407"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "CD8407", dir = "INGRESS", proto = "6", src = "104.16.0.0/13", tcp_min = 443, tcp_max = 443, desc = "CF10" }
    "nsg_lb_ab5e07"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "AB5E07", dir = "INGRESS", proto = "6", src = "104.16.0.0/13", tcp_min = 8000, tcp_max = 8000, desc = "CF10" }
    "nsg_lb_b4caf5"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "B4CAF5", dir = "INGRESS", proto = "6", src = "104.24.0.0/14", tcp_min = 80, tcp_max = 80, desc = "CF12" }
    "nsg_lb_651198"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "651198", dir = "INGRESS", proto = "6", src = "104.24.0.0/14", tcp_min = 443, tcp_max = 443, desc = "CF12" }
    "nsg_lb_d9e969"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "D9E969", dir = "INGRESS", proto = "6", src = "104.24.0.0/14", tcp_min = 8000, tcp_max = 8000, desc = "CF12" }
    "nsg_lb_f6e0ed"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "F6E0ED", dir = "INGRESS", proto = "6", src = "172.64.0.0/13", tcp_min = 80, tcp_max = 80, desc = "CF13" }
    "nsg_lb_42415b"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "42415B", dir = "INGRESS", proto = "6", src = "172.64.0.0/13", tcp_min = 443, tcp_max = 443, desc = "CF13" }
    "nsg_lb_2d72a9"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "2D72A9", dir = "INGRESS", proto = "6", src = "172.64.0.0/13", tcp_min = 8000, tcp_max = 8000, desc = "CF13" }
    "nsg_lb_bcd14c"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "BCD14C", dir = "INGRESS", proto = "6", src = "131.0.72.0/22", tcp_min = 80, tcp_max = 80, desc = "CF14" }
    "nsg_lb_a9069e"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "A9069E", dir = "INGRESS", proto = "6", src = "131.0.72.0/22", tcp_min = 443, tcp_max = 443, desc = "CF14" }
    "nsg_lb_304817"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "304817", dir = "INGRESS", proto = "6", src = "131.0.72.0/22", tcp_min = 8000, tcp_max = 8000, desc = "CF14" }
    "nsg_lb_1e0f8b"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "1E0F8B", dir = "INGRESS", proto = "all", src = "10.0.0.0/16", desc = "VCN Demo" }
    "nsg_lb_b65616"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "B65616", dir = "INGRESS", proto = "6", src = "10.0.1.239/32", tcp_min = 80, tcp_max = 80, desc = "Monitor" }
    "nsg_lb_72beaa"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "72BEAA", dir = "INGRESS", proto = "6", src = "10.0.1.239/32", tcp_min = 443, tcp_max = 443, desc = "Monitor" }
    "nsg_lb_ca5725"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "CA5725", dir = "INGRESS", proto = "6", src = "10.0.1.239/32", tcp_min = 3000, tcp_max = 3000, desc = "Monitor" }
    "nsg_lb_ec03eb"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "EC03EB", dir = "INGRESS", proto = "6", src = "173.245.48.0/20", tcp_min = 8080, tcp_max = 8080, desc = "Cloudflare to redes-failover listener 8080" }
    "nsg_lb_8d8d19"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "8D8D19", dir = "INGRESS", proto = "6", src = "103.21.244.0/22", tcp_min = 8080, tcp_max = 8080, desc = "Cloudflare to redes-failover listener 8080" }
    "nsg_lb_47acc8"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "47ACC8", dir = "INGRESS", proto = "6", src = "103.22.200.0/22", tcp_min = 8080, tcp_max = 8080, desc = "Cloudflare to redes-failover listener 8080" }
    "nsg_lb_b5e44f"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "B5E44F", dir = "INGRESS", proto = "6", src = "103.31.4.0/22", tcp_min = 8080, tcp_max = 8080, desc = "Cloudflare to redes-failover listener 8080" }
    "nsg_lb_9c723a"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "9C723A", dir = "INGRESS", proto = "6", src = "141.101.64.0/18", tcp_min = 8080, tcp_max = 8080, desc = "Cloudflare to redes-failover listener 8080" }
    "nsg_lb_6cfb8c"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "6CFB8C", dir = "INGRESS", proto = "6", src = "108.162.192.0/18", tcp_min = 8080, tcp_max = 8080, desc = "Cloudflare to redes-failover listener 8080" }
    "nsg_lb_6bdbc2"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "6BDBC2", dir = "INGRESS", proto = "6", src = "190.93.240.0/20", tcp_min = 8080, tcp_max = 8080, desc = "Cloudflare to redes-failover listener 8080" }
    "nsg_lb_bc7047"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "BC7047", dir = "INGRESS", proto = "6", src = "188.114.96.0/20", tcp_min = 8080, tcp_max = 8080, desc = "Cloudflare to redes-failover listener 8080" }
    "nsg_lb_d19cc9"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "D19CC9", dir = "INGRESS", proto = "6", src = "197.234.240.0/22", tcp_min = 8080, tcp_max = 8080, desc = "Cloudflare to redes-failover listener 8080" }
    "nsg_lb_e6022c"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "E6022C", dir = "INGRESS", proto = "6", src = "198.41.128.0/17", tcp_min = 8080, tcp_max = 8080, desc = "Cloudflare to redes-failover listener 8080" }
    "nsg_lb_95158c"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "95158C", dir = "INGRESS", proto = "6", src = "162.158.0.0/15", tcp_min = 8080, tcp_max = 8080, desc = "Cloudflare to redes-failover listener 8080" }
    "nsg_lb_525175"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "525175", dir = "INGRESS", proto = "6", src = "104.16.0.0/13", tcp_min = 8080, tcp_max = 8080, desc = "Cloudflare to redes-failover listener 8080" }
    "nsg_lb_e1e5bd"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "E1E5BD", dir = "INGRESS", proto = "6", src = "104.24.0.0/14", tcp_min = 8080, tcp_max = 8080, desc = "Cloudflare to redes-failover listener 8080" }
    "nsg_lb_a6a158"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "A6A158", dir = "INGRESS", proto = "6", src = "172.64.0.0/13", tcp_min = 8080, tcp_max = 8080, desc = "Cloudflare to redes-failover listener 8080" }
    "nsg_lb_5f57be"              = { nsg = "nsg_lb", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq", rule_id = "5F57BE", dir = "INGRESS", proto = "6", src = "131.0.72.0/22", tcp_min = 8080, tcp_max = 8080, desc = "Cloudflare to redes-failover listener 8080" }
    "nsg_restrictivo_fa4bbb"     = { nsg = "nsg_restrictivo", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaaop5ab5gh2shvh6dlgdiihmgqwqp7mjd6e2dqk6nqtbyldfj3q4pq", rule_id = "FA4BBB", dir = "INGRESS", proto = "6", src = "0.0.0.0/0", tcp_min = 22, tcp_max = 22, desc = "SSH" }
    "nsg_restrictivo_be1aef"     = { nsg = "nsg_restrictivo", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaaop5ab5gh2shvh6dlgdiihmgqwqp7mjd6e2dqk6nqtbyldfj3q4pq", rule_id = "BE1AEF", dir = "INGRESS", proto = "1", src = "0.0.0.0/0", icmp_type = 8, desc = "Allow ping" }
    "nsg_restrictivo_c016c3"     = { nsg = "nsg_restrictivo", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaaop5ab5gh2shvh6dlgdiihmgqwqp7mjd6e2dqk6nqtbyldfj3q4pq", rule_id = "C016C3", dir = "EGRESS", proto = "all", dst = "0.0.0.0/0", desc = "Egress Rule" }
    "nsg_so_2ad444"              = { nsg = "nsg_so", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaaojrj5gz3ejqxddxf2qbriqwf77gaekdepsgjzwn3kgp7bmxcceda", rule_id = "2AD444", dir = "INGRESS", proto = "6", src = "0.0.0.0/0", tcp_min = 22, tcp_max = 22, desc = "SSH REMOTO" }
    "nsg_so_e9c0bb"              = { nsg = "nsg_so", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaaojrj5gz3ejqxddxf2qbriqwf77gaekdepsgjzwn3kgp7bmxcceda", rule_id = "E9C0BB", dir = "INGRESS", proto = "1", src = "0.0.0.0/0", icmp_type = 8, desc = "Ping" }
    "nsg_so_9a986d"              = { nsg = "nsg_so", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaaojrj5gz3ejqxddxf2qbriqwf77gaekdepsgjzwn3kgp7bmxcceda", rule_id = "9A986D", dir = "INGRESS", proto = "6", src = "0.0.0.0/0", tcp_min = 80, tcp_max = 80, desc = "HTTP" }
    "nsg_so_9f73f5"              = { nsg = "nsg_so", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaaojrj5gz3ejqxddxf2qbriqwf77gaekdepsgjzwn3kgp7bmxcceda", rule_id = "9F73F5", dir = "INGRESS", proto = "6", src = "0.0.0.0/0", tcp_min = 443, tcp_max = 443, desc = "HTTPS" }
    "nsg_so_224344"              = { nsg = "nsg_so", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaaojrj5gz3ejqxddxf2qbriqwf77gaekdepsgjzwn3kgp7bmxcceda", rule_id = "224344", dir = "EGRESS", proto = "all", dst = "0.0.0.0/0", desc = "All Protocols Traffic" }
    "nsg_so_a0f006"              = { nsg = "nsg_so", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaaojrj5gz3ejqxddxf2qbriqwf77gaekdepsgjzwn3kgp7bmxcceda", rule_id = "A0F006", dir = "INGRESS", proto = "6", src = "0.0.0.0/0", tcp_min = 21, tcp_max = 21, desc = "FTP Server" }
    "nsg_so_b9a90b"              = { nsg = "nsg_so", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaaojrj5gz3ejqxddxf2qbriqwf77gaekdepsgjzwn3kgp7bmxcceda", rule_id = "B9A90B", dir = "INGRESS", proto = "6", src = "0.0.0.0/0", tcp_min = 3306, tcp_max = 3306, desc = "Allow MySQL" }
    "nsg_so_ae5c9a"              = { nsg = "nsg_so", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaaojrj5gz3ejqxddxf2qbriqwf77gaekdepsgjzwn3kgp7bmxcceda", rule_id = "AE5C9A", dir = "INGRESS", proto = "6", src = "0.0.0.0/0", tcp_min = 8000, tcp_max = 8000, desc = "Web APP" }
    "nsg_so_6c345e"              = { nsg = "nsg_so", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaaojrj5gz3ejqxddxf2qbriqwf77gaekdepsgjzwn3kgp7bmxcceda", rule_id = "6C345E", dir = "INGRESS", proto = "6", src = "0.0.0.0/0", tcp_min = 3001, tcp_max = 3001, desc = "Kuma" }
    "nsg_so_b34605"              = { nsg = "nsg_so", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaaojrj5gz3ejqxddxf2qbriqwf77gaekdepsgjzwn3kgp7bmxcceda", rule_id = "B34605", dir = "INGRESS", proto = "6", src = "0.0.0.0/0", tcp_min = 6443, tcp_max = 6443, desc = "K3s" }
    "nsg_so_0177b5"              = { nsg = "nsg_so", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaaojrj5gz3ejqxddxf2qbriqwf77gaekdepsgjzwn3kgp7bmxcceda", rule_id = "0177B5", dir = "INGRESS", proto = "6", src = "0.0.0.0/0", tcp_min = 30443, tcp_max = 30443, desc = "Traefik HTTPS" }
    "nsg_so_c1cd8e"              = { nsg = "nsg_so", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaaojrj5gz3ejqxddxf2qbriqwf77gaekdepsgjzwn3kgp7bmxcceda", rule_id = "C1CD8E", dir = "INGRESS", proto = "6", src = "0.0.0.0/0", tcp_min = 30080, tcp_max = 30080, desc = "Traefik HTTP" }
    "nsg_so_c58d24"              = { nsg = "nsg_so", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaaojrj5gz3ejqxddxf2qbriqwf77gaekdepsgjzwn3kgp7bmxcceda", rule_id = "C58D24", dir = "INGRESS", proto = "6", src = "0.0.0.0/0", tcp_min = 18789, tcp_max = 18789, desc = "OpenClaw" }
    "nsg_so_417c56"              = { nsg = "nsg_so", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaaojrj5gz3ejqxddxf2qbriqwf77gaekdepsgjzwn3kgp7bmxcceda", rule_id = "417C56", dir = "INGRESS", proto = "17", src = "10.0.1.0/24", udp_min = 51820, udp_max = 51820, desc = "WireGuard from NLB subnet" }
    "nsg_so_c940b2"              = { nsg = "nsg_so", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaaojrj5gz3ejqxddxf2qbriqwf77gaekdepsgjzwn3kgp7bmxcceda", rule_id = "C940B2", dir = "INGRESS", proto = "6", src = "10.0.1.0/24", tcp_min = 30090, tcp_max = 30090, desc = "LB to redes-demo NodePort" }
    "nsg_ig_quick_action_fd275e" = { nsg = "nsg_ig_quick_action", nsg_id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaap4tpyla3vfm2o2nvtifkq3frogj4634viinjfmr53nu2vta7pjda", rule_id = "FD275E", dir = "EGRESS", proto = "all", dst = "0.0.0.0/0" }
  }

  demo_vcn_nsg_ids = {
    nsg_nlb_wireguard   = oci_core_network_security_group.nsg_nlb_wireguard.id
    nsg_lb              = oci_core_network_security_group.nsg_lb.id
    nsg_restrictivo     = oci_core_network_security_group.nsg_restrictivo.id
    nsg_so              = oci_core_network_security_group.nsg_so.id
    nsg_ig_quick_action = oci_core_network_security_group.nsg_ig_quick_action.id
  }
}

resource "oci_core_network_security_group_security_rule" "demo_vcn_rules" {
  for_each = local.demo_vcn_nsg_rules

  network_security_group_id = local.demo_vcn_nsg_ids[each.value.nsg]
  direction                 = each.value.dir
  protocol                  = each.value.proto
  description               = lookup(each.value, "desc", null)
  stateless                 = false
  source                    = lookup(each.value, "src", null)
  source_type               = lookup(each.value, "src", null) != null ? "CIDR_BLOCK" : null
  destination               = lookup(each.value, "dst", null)
  destination_type          = lookup(each.value, "dst", null) != null ? "CIDR_BLOCK" : null

  dynamic "tcp_options" {
    for_each = lookup(each.value, "tcp_min", null) != null ? [1] : []
    content {
      destination_port_range {
        min = each.value.tcp_min
        max = each.value.tcp_max
      }
    }
  }

  dynamic "udp_options" {
    for_each = lookup(each.value, "udp_min", null) != null ? [1] : []
    content {
      destination_port_range {
        min = each.value.udp_min
        max = each.value.udp_max
      }
    }
  }

  dynamic "icmp_options" {
    for_each = lookup(each.value, "icmp_type", null) != null ? [1] : []
    content {
      type = each.value.icmp_type
      code = lookup(each.value, "icmp_code", null)
    }
  }
}
