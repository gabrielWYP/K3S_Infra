# Native Terraform import blocks for OCI-AA-DEMOS resources

# --- demoVCN Networking ---
import {
  to = oci_core_vcn.demo_vcn
  id = "ocid1.vcn.oc1.iad.amaaaaaaiftoztqa2gh4sblwf5mg2grhlkptjsn6an4lotoitrtdnu4chfwq"
}

import {
  to = oci_core_internet_gateway.igw_demovcn
  id = "ocid1.internetgateway.oc1.iad.aaaaaaaarozyccv2nrw5u3v3uzjydauinqu5lcevjej24j3t5xpvhlgiijla"
}

import {
  to = oci_core_nat_gateway.nat_subnet
  id = "ocid1.natgateway.oc1.iad.aaaaaaaaeeyvpz3ccshr7hupl53q6cmbrvxtfhh7myvkveq5xgukupq3kceq"
}

import {
  to = oci_core_service_gateway.service_demovcn
  id = "ocid1.servicegateway.oc1.iad.aaaaaaaalbqmxmcp7gzspyf7z5k6gkio7c7qglmrrhivezqmujr2726tlv6a"
}

import {
  to = oci_core_local_peering_gateway.lpg_prd_dev
  id = "ocid1.localpeeringgateway.oc1.iad.aaaaaaaa4k6ztdepenc66ojbtfwijna4lc764ovbchpq7ti2orutkvhgloda"
}

import {
  to = oci_core_local_peering_gateway.lpg_lab3
  id = "ocid1.localpeeringgateway.oc1.iad.aaaaaaaaogjs7o53l4dwkob6gxaxbkln7ji3zrasa6zfgmti6c6nsxz4mlzq"
}

import {
  to = oci_core_route_table.demovcn_rt
  id = "ocid1.routetable.oc1.iad.aaaaaaaazhlnghdawtau7shdrojzsyu3lwwe24hwfjxpsg73gihaxvirdsjq"
}

import {
  to = oci_core_route_table.demo_rt_private
  id = "ocid1.routetable.oc1.iad.aaaaaaaa723knt3lsi5giyde7sh4esulq33h42cngixrhxqetrtijq7kwo2q"
}

import {
  to = oci_core_default_security_list.default_sl_demovcn
  id = "ocid1.securitylist.oc1.iad.aaaaaaaazueidrzs6rfeqwsicoitwlx7jvkwlq3ymgppfzsmkkapd7lbpnla"
}

import {
  to = oci_core_security_list.sl_demovcn
  id = "ocid1.securitylist.oc1.iad.aaaaaaaar2be3aaawkyp7oxafhgiix7wpfll4vaib2hixibac57judho2ldq"
}

import {
  to = oci_core_security_list.sl_privado
  id = "ocid1.securitylist.oc1.iad.aaaaaaaafr773p2weotkpqyrmngue4phjpogufcbsun5w6oxvdlrdyulfypa"
}

import {
  to = oci_core_security_list.lab2_sl
  id = "ocid1.securitylist.oc1.iad.aaaaaaaais3omhlck3f25dsj2rs3x7hgzv7bh5ztwo7rk5u3xrue6i74gk2a"
}

import {
  to = oci_core_subnet.public_subnet1
  id = "ocid1.subnet.oc1.iad.aaaaaaaaei3q5bvpjlbgax5dyk2lhh6vdagoevmigd3zj6ig7ngzurh4wrdq"
}

import {
  to = oci_core_subnet.private_subnet1
  id = "ocid1.subnet.oc1.iad.aaaaaaaakblcgbxnnigmmuk6rb54uddykwlz4wf3t7pd3v4rnogu6wc32cmq"
}

import {
  to = oci_core_subnet.lab2_cloud
  id = "ocid1.subnet.oc1.iad.aaaaaaaamwouzpqsgpicgk6xmdioh2t7t5sbnw5qvzzka76h56tmgoiuff2q"
}

import {
  to = oci_core_subnet.lab2_dr_recovery
  id = "ocid1.subnet.oc1.iad.aaaaaaaau7lboiwuhveujtaapgarcyyd4t74sxuypjkh7e3ebs4ljqq24yya"
}

import {
  to = oci_core_public_ip.ip_gabo_nueva
  id = "ocid1.publicip.oc1.iad.amaaaaaaiftoztqatxidgdmgxszk5dgysceebazprfzpzxksrlgyliqkqoga"
}

# --- NSGs & NSG Rules ---
import {
  to = oci_core_network_security_group.nsg_nlb_wireguard
  id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaarwzss7weaqxbb5v4qlluqwb7a7ihxjcvaqbgsczawuvuxi3omlwa"
}

import {
  to = oci_core_network_security_group.nsg_lb
  id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaai3q43iqqcozo4l5v33f3u6smwlb2sosbjw5adrnirtefybd2rhsq"
}

import {
  to = oci_core_network_security_group.nsg_restrictivo
  id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaaop5ab5gh2shvh6dlgdiihmgqwqp7mjd6e2dqk6nqtbyldfj3q4pq"
}

import {
  to = oci_core_network_security_group.nsg_so
  id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaaojrj5gz3ejqxddxf2qbriqwf77gaekdepsgjzwn3kgp7bmxcceda"
}

import {
  to = oci_core_network_security_group.nsg_ig_quick_action
  id = "ocid1.networksecuritygroup.oc1.iad.aaaaaaaap4tpyla3vfm2o2nvtifkq3frogj4634viinjfmr53nu2vta7pjda"
}

import {
  for_each = local.demo_vcn_nsg_rules
  to       = oci_core_network_security_group_security_rule.demo_vcn_rules[each.key]
  id       = "networkSecurityGroups/${each.value.nsg_id}/securityRules/${each.value.rule_id}"
}

# --- VCN_DEV Networking ---
import {
  to = oci_core_vcn.vcn_dev
  id = "ocid1.vcn.oc1.iad.amaaaaaaiftoztqa46ud2bf4e47dw44htvo54h333bkacvksgxlccjchu4xa"
}

import {
  to = oci_core_local_peering_gateway.lp_gw
  id = "ocid1.localpeeringgateway.oc1.iad.aaaaaaaahxgvoty6ipo5laalxz2srapgiumuutfxufeobgdqmh644pvpcnoq"
}

import {
  to = oci_core_route_table.route_table_privado_dev
  id = "ocid1.routetable.oc1.iad.aaaaaaaauv2tu7tg6i6jhz2c6p4ngsk4336boi26k2dzlzqtndfptqxtzfiq"
}

import {
  to = oci_core_default_security_list.default_sl_vcn_dev
  id = "ocid1.securitylist.oc1.iad.aaaaaaaa3vmdp2qduirkttqgwpzoa2737kch5muykwlet6llhpbyyh3y6xsa"
}

import {
  to = oci_core_subnet.sn_privada_01
  id = "ocid1.subnet.oc1.iad.aaaaaaaamh3bx3ndvh4aw33tsd3dfz3buufsizr7z4kteoi2v4tgrtcoilhq"
}

# --- OKE VCN Networking ---
import {
  to = oci_core_vcn.oke_vcn
  id = "ocid1.vcn.oc1.iad.amaaaaaaiftoztqam5uhrxrg6hcs3zj7emjotbmfcv4hmzhnlk47hztargxq"
}

import {
  to = oci_core_internet_gateway.oke_igw
  id = "ocid1.internetgateway.oc1.iad.aaaaaaaanxtoz76fqc5365dzjp7m2hx3r7plfsymd3nhqz2bteu2ugctkc6q"
}

import {
  to = oci_core_nat_gateway.oke_ngw
  id = "ocid1.natgateway.oc1.iad.aaaaaaaai25y7uek2f2aq7xjcauyu4mpa67mhyfhpwtfdvwdhnlefw4kl4kq"
}

import {
  to = oci_core_service_gateway.oke_sgw
  id = "ocid1.servicegateway.oc1.iad.aaaaaaaahie3p3yqdrfvrtjsjfi22gmn25tuf7dl45xhxahe6mny4ziz2yra"
}

import {
  to = oci_core_default_route_table.oke_public_rt
  id = "ocid1.routetable.oc1.iad.aaaaaaaanbt4nfyztlnhyaq6p2bta4yvez42ffct7pokjbnyei5l4n643awa"
}

import {
  to = oci_core_route_table.oke_private_rt
  id = "ocid1.routetable.oc1.iad.aaaaaaaarwjhb3vokyg3ajurysvcek3uylwwyz2u6bfarsqxen7nryue4hvq"
}

import {
  to = oci_core_default_security_list.oke_svclb_seclist
  id = "ocid1.securitylist.oc1.iad.aaaaaaaarfgntc4if3mjp6mf37ls575ogskhzx3jqg5kn5bfek5lpysp7s2q"
}

import {
  to = oci_core_security_list.oke_api_endpoint_seclist
  id = "ocid1.securitylist.oc1.iad.aaaaaaaacbqn27t5eerl2nxebaopahb2vyegzok4mufyghgy4lrpbkfsllsa"
}

import {
  to = oci_core_security_list.oke_node_seclist
  id = "ocid1.securitylist.oc1.iad.aaaaaaaaxhubf4xlmyu4hpk7ymp4fmojsnpuxhjmzhourmdf6fhpqym6wtpq"
}

import {
  to = oci_core_subnet.oke_api_endpoint_subnet
  id = "ocid1.subnet.oc1.iad.aaaaaaaam4ryqzvvglbdio6kpcxzyghhez3rrszqukzshxadiy6kjwbf5jva"
}

import {
  to = oci_core_subnet.oke_node_subnet
  id = "ocid1.subnet.oc1.iad.aaaaaaaasuio6o3akttp7cuwqewak7fve3osiuuh5zpacxph5ala6yngmtlq"
}

import {
  to = oci_core_subnet.oke_svclb_subnet
  id = "ocid1.subnet.oc1.iad.aaaaaaaag2vc4rikvv62bk23tumdjutqhpvrctd6375ezglja575kxqd3w2a"
}

# --- Compute & Storage ---
import {
  to = oci_core_instance.gabo_vm_arm
  id = "ocid1.instance.oc1.iad.anuwcljtiftoztqcn2nahulrdnn46nrlkgmyjyzvdirxnqiroejxbgn7os6q"
}

import {
  to = oci_core_instance.kuma_monitor_v2
  id = "ocid1.instance.oc1.iad.anuwcljtiftoztqcdfwqo3te7xzuzs54qjfmfm33hxlhmsiuez2smi7tmlwa"
}

import {
  to = oci_core_volume.bv_gabo_free
  id = "ocid1.volume.oc1.iad.abuwcljtlbqimmrgpwrjha574nyn6xt4h2spuwq7xowccbcxabctw2mh7gfq"
}

import {
  to = oci_core_volume_attachment.bv_gabo_free_attachment
  id = "ocid1.volumeattachment.oc1.iad.anuwcljtiftoztqcbbzfhscjerwp2vr7v7yufix5bw72aqfm55i2sm24fgnq"
}

# --- Load Balancers ---
import {
  to = oci_load_balancer_load_balancer.free_lb_gabo
  id = "ocid1.loadbalancer.oc1.iad.aaaaaaaaedysdzyyhdvsx3pqvtyem4zx2b5bsn4rowyb5wcbxyhj34smsk4a"
}

import {
  to = oci_load_balancer_backend_set.gabo_k3s_backend
  id = "loadBalancers/ocid1.loadbalancer.oc1.iad.aaaaaaaaedysdzyyhdvsx3pqvtyem4zx2b5bsn4rowyb5wcbxyhj34smsk4a/backendSets/Gabo_K3S_Backend"
}

import {
  to = oci_load_balancer_backend.k3s_node
  id = "loadBalancers/ocid1.loadbalancer.oc1.iad.aaaaaaaaedysdzyyhdvsx3pqvtyem4zx2b5bsn4rowyb5wcbxyhj34smsk4a/backendSets/Gabo_K3S_Backend/backends/10.0.2.30:30080"
}

import {
  to = oci_load_balancer_backend_set.redes_failover
  id = "loadBalancers/ocid1.loadbalancer.oc1.iad.aaaaaaaaedysdzyyhdvsx3pqvtyem4zx2b5bsn4rowyb5wcbxyhj34smsk4a/backendSets/redes-failover"
}

import {
  to = oci_load_balancer_backend.redes_failover_primary
  id = "loadBalancers/ocid1.loadbalancer.oc1.iad.aaaaaaaaedysdzyyhdvsx3pqvtyem4zx2b5bsn4rowyb5wcbxyhj34smsk4a/backendSets/redes-failover/backends/10.0.2.30:30090"
}

import {
  to = oci_load_balancer_backend.redes_failover_backup
  id = "loadBalancers/ocid1.loadbalancer.oc1.iad.aaaaaaaaedysdzyyhdvsx3pqvtyem4zx2b5bsn4rowyb5wcbxyhj34smsk4a/backendSets/redes-failover/backends/10.200.10.100:80"
}

import {
  to = oci_load_balancer_listener.listener_full_strict
  id = "loadBalancers/ocid1.loadbalancer.oc1.iad.aaaaaaaaedysdzyyhdvsx3pqvtyem4zx2b5bsn4rowyb5wcbxyhj34smsk4a/listeners/Listener_Full_Strict"
}

import {
  to = oci_load_balancer_listener.listener_http
  id = "loadBalancers/ocid1.loadbalancer.oc1.iad.aaaaaaaaedysdzyyhdvsx3pqvtyem4zx2b5bsn4rowyb5wcbxyhj34smsk4a/listeners/listener_lb_2026-0111-1903"
}

import {
  to = oci_load_balancer_listener.listener_redes_failover
  id = "loadBalancers/ocid1.loadbalancer.oc1.iad.aaaaaaaaedysdzyyhdvsx3pqvtyem4zx2b5bsn4rowyb5wcbxyhj34smsk4a/listeners/redes-failover"
}

import {
  to = oci_network_load_balancer_network_load_balancer.nlb_wireguard
  id = "ocid1.networkloadbalancer.oc1.iad.amaaaaaaiftoztqaqhf2dqecarcil5xqjnty5ilgdv3vp64clihnnscb53oq"
}

import {
  to = oci_network_load_balancer_backend_set.wg_backend
  id = "networkLoadBalancers/ocid1.networkloadbalancer.oc1.iad.amaaaaaaiftoztqaqhf2dqecarcil5xqjnty5ilgdv3vp64clihnnscb53oq/backendSets/wg-backend"
}

import {
  to = oci_network_load_balancer_backend.wg_gateway
  id = "networkLoadBalancers/ocid1.networkloadbalancer.oc1.iad.amaaaaaaiftoztqaqhf2dqecarcil5xqjnty5ilgdv3vp64clihnnscb53oq/backendSets/wg-backend/backends/10.0.2.30:51820"
}

import {
  to = oci_network_load_balancer_listener.wg_udp
  id = "networkLoadBalancers/ocid1.networkloadbalancer.oc1.iad.amaaaaaaiftoztqaqhf2dqecarcil5xqjnty5ilgdv3vp64clihnnscb53oq/listeners/wg-udp"
}

# --- OKE ---
import {
  to = oci_containerengine_cluster.k8s_gabo_basic
  id = "ocid1.cluster.oc1.iad.aaaaaaaa7562xdb2vvkpozexgzm6er4pltt6z7z2lkrsqknprc2c6p4enalq"
}

import {
  to = oci_containerengine_node_pool.gabo_pool
  id = "ocid1.nodepool.oc1.iad.aaaaaaaaydhewwago7arzurpkpgpnwusmod5zdmedrshneq47nsktfvjuf5a"
}

# --- Databases ---
import {
  to = oci_database_autonomous_database.prueba_db_gabo
  id = "ocid1.autonomousdatabase.oc1.iad.anuwcljsiftoztqactw62u2jivlg35skzeqaua6w6xtwz6bdzxygm64ue4va"
}

import {
  to = oci_mysql_mysql_db_system.mysql_heatwave_demo
  id = "ocid1.mysqldbsystem.oc1.iad.aaaaaaaaqxogojessbro6r2ym6ircl72txlhltxmpmpezzkt22h4tcrepgaq"
}

import {
  to = oci_database_tools_database_tools_connection.connection_gabo_adb
  id = "ocid1.databasetoolsconnection.oc1.iad.amaaaaaaiftoztqatlqckin7wituqor7bs7jhpchfxsgxtycku3u2t7o3ora"
}

# --- Object Storage & OCIR ---
import {
  to = oci_objectstorage_bucket.bucket_demos_web
  id = "n/id39lkzyqahe/b/bucketDemosWEB"
}

import {
  to = oci_objectstorage_bucket.storage_bucket_pasivo
  id = "n/id39lkzyqahe/b/StorageBucket-Pasivo"
}

import {
  to = oci_artifacts_container_repository.gabo_repo_publico_mysql
  id = "ocid1.containerrepo.oc1.iad.0.id39lkzyqahe.aaaaaaaaum4yb2pt6wjbnqmmrtlxav4wj4uyls6tg23uwcfx3swj52lkv5yq"
}

# --- Serverless & Messaging ---
import {
  to = oci_functions_application.mi_app
  id = "ocid1.fnapp.oc1.iad.amaaaaaaiftoztqatv643zhxgf4qshubaup6zh4ommj2anammv3uzypfbchq"
}

import {
  to = oci_functions_function.frutas
  id = "ocid1.fnfunc.oc1.iad.amaaaaaaiftoztqaccmegw2c53xlwmc24hkh62ldwbeoam2af4knuxnjixsq"
}

import {
  to = oci_queue_queue.ulima
  id = "ocid1.queue.oc1.iad.amaaaaaaiftoztqaryknk424a7bdgdko6ti46ph2uqrwfwyc6xlznmift7eq"
}

# --- KMS, Bastion, Logging, IAM, Data Science ---
import {
  to = oci_kms_vault.vault_gabo
  id = "ocid1.vault.oc1.iad.ejul4uo3aadvs.abuwcljsdcr7yfpmvj4gkonljhvhoma4b43ltzpnnhtqrg4qhvqzptj2rypa"
}

import {
  to = oci_kms_key.encryption_key_gabo
  id = "managementEndpoint/https://ejul4uo3aadvs-management.kms.us-ashburn-1.oraclecloud.com/keys/ocid1.key.oc1.iad.ejul4uo3aadvs.abuwcljtu5pjdbg3rlqhhx3oa6z3pvup47achc3fsyr3yfwlffmrgyivuwsa"
}

import {
  to = oci_kms_key.secrets_aes_gabo
  id = "managementEndpoint/https://ejul4uo3aadvs-management.kms.us-ashburn-1.oraclecloud.com/keys/ocid1.key.oc1.iad.ejul4uo3aadvs.abuwcljtmlq7ic2kuzuobgtn3as5zuroj35erdn5xmq3mswybub7dpzw5u6a"
}

import {
  to = oci_vault_secret.secret_for_adb
  id = "ocid1.vaultsecret.oc1.iad.amaaaaaaiftoztqau5afduyk3wyrh66fqjaxhslghkjiw67pmjm2lm4wj7eq"
}

import {
  to = oci_bastion_bastion.bastion_free_v2
  id = "ocid1.bastion.oc1.iad.amaaaaaaiftoztqaucp7gshmfwqmnygfzbpblxfag7p5gho6uwvylgs6ebuq"
}

import {
  to = oci_logging_log_group.log_frutas
  id = "ocid1.loggroup.oc1.iad.amaaaaaaiftoztqa3iidkxncchuyi5exgvqoa2zla2dz2d5yvwx622gvx3ja"
}

import {
  to = oci_logging_log.mi_app_invoke
  id = "logGroupId/ocid1.loggroup.oc1.iad.amaaaaaaiftoztqa3iidkxncchuyi5exgvqoa2zla2dz2d5yvwx622gvx3ja/logId/ocid1.log.oc1.iad.amaaaaaaiftoztqahj4ddv3dd5edaffwlh7feb6rp2gsi5oclktufovnm3ea"
}

import {
  to = oci_logging_log_group.default_group_2025_1009_2105
  id = "ocid1.loggroup.oc1.iad.amaaaaaaiftoztqaj45kopefq5f577iyp7s6a32nejszhwxz3lmxnpa7utdq"
}

import {
  to = oci_logging_log.free_lb_error
  id = "logGroupId/ocid1.loggroup.oc1.iad.amaaaaaaiftoztqaj45kopefq5f577iyp7s6a32nejszhwxz3lmxnpa7utdq/logId/ocid1.log.oc1.iad.amaaaaaaiftoztqa47t5udgcc36ht5a2rurwzrvukr6hhvoaishjztou5yaa"
}

import {
  to = oci_logging_log.old_lb_error_2025_1009
  id = "logGroupId/ocid1.loggroup.oc1.iad.amaaaaaaiftoztqaj45kopefq5f577iyp7s6a32nejszhwxz3lmxnpa7utdq/logId/ocid1.log.oc1.iad.amaaaaaaiftoztqaqbjqvqayve5qzuc4ovqyd332rnq5nvbc37jmz3xnlvna"
}

import {
  to = oci_logging_log_group.default_group_2025_1009_2053
  id = "ocid1.loggroup.oc1.iad.amaaaaaaiftoztqasxfqngjzfvirxel6p44dicp3hfjkkn3johv25gd5rzza"
}

import {
  to = oci_logging_log.old_lb_web_error
  id = "logGroupId/ocid1.loggroup.oc1.iad.amaaaaaaiftoztqasxfqngjzfvirxel6p44dicp3hfjkkn3johv25gd5rzza/logId/ocid1.log.oc1.iad.amaaaaaaiftoztqaex2kmvjza5lo5osrnwxes53y6dzmhjrsg62wwsky5doa"
}

import {
  to = oci_identity_policy.osmh_policies
  id = "ocid1.policy.oc1..aaaaaaaay2gsxp4n273nrpppbwcexy2srdxxt2r6d3l7mp754gcd7b3nd5cq"
}

import {
  to = oci_datascience_project.mlops_mango_destilation
  id = "ocid1.datascienceproject.oc1.iad.amaaaaaaiftoztqatjfjzbdlz7yrfj5dzsme7kf4miezrub3a5ojf3enc4gq"
}
