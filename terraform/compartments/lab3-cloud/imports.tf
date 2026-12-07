# Native Terraform import blocks for LAB3_CLOUD resources

import {
  to = oci_core_vcn.vcn_lab3
  id = "ocid1.vcn.oc1.iad.amaaaaaaiftoztqafqrejpz7uk5vlbthkat7inbg2f6xbmnc34fdzvmdcziq"
}

import {
  to = oci_core_internet_gateway.igw_lab3
  id = "ocid1.internetgateway.oc1.iad.aaaaaaaa6m3mh26jognu277t4zmhyxuepxs32u2mmjmhras3nldksvblcyza"
}

import {
  to = oci_core_nat_gateway.ngw_lab3
  id = "ocid1.natgateway.oc1.iad.aaaaaaaaadsi5h7ofwb4jzn2nj5pn4ot24bnx3flffbbnzns2eymlntstaxq"
}

import {
  to = oci_core_service_gateway.swg_lab3
  id = "ocid1.servicegateway.oc1.iad.aaaaaaaavsrllzxcvdbtkq2zz6eq24rf2eg3kjzbfq2iwajvsjxr4ttjaaiq"
}

import {
  to = oci_core_local_peering_gateway.lpg_lab3
  id = "ocid1.localpeeringgateway.oc1.iad.aaaaaaaawldi3t52ufur4im2nu7vt4b7uwdtveq5pev3awfcikrjmdandq7q"
}

import {
  to = oci_core_route_table.route_table_lab3
  id = "ocid1.routetable.oc1.iad.aaaaaaaag2c3ibx5mgtxdekjr35qkkbduhcezh5redmpzyqqlgqrazizynsa"
}

import {
  to = oci_core_route_table.rt_privada
  id = "ocid1.routetable.oc1.iad.aaaaaaaalt6hteyidtgdvffjdtmwh324jg2g5pl7kr7mzbcxrmdlmtqlbfna"
}

import {
  to = oci_core_default_security_list.default_sl_vcn_lab3
  id = "ocid1.securitylist.oc1.iad.aaaaaaaacrfd23xhcxtelrsmyqnrodmrxkdw5dcxp7ndwknnzd7ylnm5t4wq"
}

import {
  to = oci_core_security_list.sl_privado
  id = "ocid1.securitylist.oc1.iad.aaaaaaaaxepqwmztsxqvqynlk3gv5kwwkm46zvwkrcm5fvo3tiycy4oakaja"
}

import {
  to = oci_core_subnet.lab3_publica
  id = "ocid1.subnet.oc1.iad.aaaaaaaap2ykxee6pqkid6zblcdr3cnfnrie3hvssrjg45nkd26z4yo4huhq"
}

import {
  to = oci_core_subnet.lab3_privada
  id = "ocid1.subnet.oc1.iad.aaaaaaaabouveoxlgaqo3hiil3tm5sfp5wurlkj4xyli2pn4hgi533adpufa"
}

import {
  to = oci_core_network_security_group.nsg_lab3
  id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaapvsb3mwi74arzlzbb4nvb2shellqpknw2bqh67mddlbanrfzwpmq"
}

import {
  for_each = local.nsg_lab3_rules
  to       = oci_core_network_security_group_security_rule.nsg_lab3_rules[each.key]
  id       = "networkSecurityGroups/ocid1.networksecuritygroup.oc1.iad.aaaaaaaapvsb3mwi74arzlzbb4nvb2shellqpknw2bqh67mddlbanrfzwpmq/securityRules/${each.value.id}"
}

import {
  to = oci_bastion_bastion.bastion_ulima_v2
  id = "ocid1.bastion.oc1.iad.amaaaaaaiftoztqaoxau5wx665ocb4ymmior76p6bnhvaatz3g2gzrcd44na"
}

import {
  to = oci_functions_application.lab4_functions
  id = "ocid1.fnapp.oc1.iad.amaaaaaaiftoztqazxluwdiwhu52ffm3ayj43apxf7snpu2g7mfoqtefh7ta"
}

import {
  to = oci_streaming_stream.ulima
  id = "ocid1.stream.oc1.iad.amaaaaaaiftoztqapsvath77sha62qfrpfcyrk3risvgyaenww36qvp6qeja"
}

import {
  to = oci_logging_log_group.default_group_lab3
  id = "ocid1.loggroup.oc1.iad.amaaaaaaiftoztqac5llzpkh5g3zfrn4yeqyrcmi6tkzkwsqat5lybspmarq"
}

import {
  to = oci_logging_log.lb_error_orphaned
  id = "logGroupId/ocid1.loggroup.oc1.iad.amaaaaaaiftoztqac5llzpkh5g3zfrn4yeqyrcmi6tkzkwsqat5lybspmarq/logId/ocid1.log.oc1.iad.amaaaaaaiftoztqaxudrogcdtu56qhvuj7hl62o5aaes47trrodmvz4fpkqq"
}
