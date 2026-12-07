# Native Terraform import blocks for root tenancy resources

# Compartments
import {
  to = oci_identity_compartment.prd
  id = "ocid1.compartment.oc1..aaaaaaaamy5kkw27nonethwdysn4vlah6sk4ebt27a3b6gtjygt73jbjrkra"
}

import {
  to = oci_identity_compartment.prd_app
  id = "ocid1.compartment.oc1..aaaaaaaafqkxxnax6oaqvnikwvwfpg74v3a23tmlv7ws4etqrtlshjnrl64q"
}

import {
  to = oci_identity_compartment.prd_db
  id = "ocid1.compartment.oc1..aaaaaaaaykl4ku3uc2wg35pcw3azruvr37jzf64uzelnizn3mwjycvy5fbkq"
}

import {
  to = oci_identity_compartment.dev
  id = "ocid1.compartment.oc1..aaaaaaaahiuqxwrrwaapcsflcem5xbpmx7qt4ox246vuvclpemqc54qavv7a"
}

import {
  to = oci_identity_compartment.dev_app
  id = "ocid1.compartment.oc1..aaaaaaaapwl554cjggiamqvajdraafbf5eosvdbpzmdnch6wx53dffz3j2fq"
}

import {
  to = oci_identity_compartment.dev_db
  id = "ocid1.compartment.oc1..aaaaaaaawyxhl36du5adpdrn7nas5tdfwhckc5yhvwyagdb4xs7mvqkb5adq"
}

import {
  to = oci_identity_compartment.oci_aa_demos
  id = "ocid1.compartment.oc1..aaaaaaaahrmxv35443m3ntdva3fp3tmz3pfyfnaysjbhx3pi4snqbtwn2qrq"
}

import {
  to = oci_identity_compartment.lab3_cloud
  id = "ocid1.compartment.oc1..aaaaaaaae2b7lwqnidvoywcuz74oxkabrrubacuxd6ws6yv5tyxj5li3cpga"
}

import {
  to = oci_identity_compartment.demo1
  id = "ocid1.compartment.oc1..aaaaaaaalcdiwxqejjpzy7uukxnul46erqpdth4dgib7cqoa2srtdf7lz27a"
}

# IAM Policies
import {
  to = oci_identity_policy.billing_read
  id = "ocid1.policy.oc1..aaaaaaaaa6cjgoo44xy6dzanjbfldp5kcii5ycskwe2jfqs6yvxjyih7p3bq"
}

import {
  to = oci_identity_policy.demo_condition
  id = "ocid1.policy.oc1..aaaaaaaacucshgcvjrkhy5g4d7h5brbkso4fb4nv3464cy33qz636uymzwba"
}

import {
  to = oci_identity_policy.k8s_pvcs
  id = "ocid1.policy.oc1..aaaaaaaagnwifmx6yxrvdhscr5nalg6siqplzs5s5mxkgukzbvtxy3b5vf4q"
}

import {
  to = oci_identity_policy.k8s_autoscaler_policy
  id = "ocid1.policy.oc1..aaaaaaaaliekqm77blpprkf5ghx7qimfl6ngtdyppon4o5h2u4hohs44v2ta"
}

import {
  to = oci_identity_policy.policy_ds
  id = "ocid1.policy.oc1..aaaaaaaau2rkn363d32t54qko5u7fu3vbr55c6vpdl2x5joxtdz5dcyvbapa"
}

import {
  to = oci_identity_policy.policy_fn
  id = "ocid1.policy.oc1..aaaaaaaa4wnqqv5ke4jauzw3h6c6w6ngbgg2qfy5b37oq7rkkdc7ewwvfeba"
}

import {
  to = oci_identity_policy.politica_acceso_vm_objs
  id = "ocid1.policy.oc1..aaaaaaaa54fobciutmvy7ehmcptq7gprqm3becqssm63yij3fwzossabeo5a"
}

import {
  to = oci_identity_policy.politica_non_moving
  id = "ocid1.policy.oc1..aaaaaaaahppim3a5mlgr3b5iycx3xg4l4ym7p7jdkk5svgikciyqib2z6vaq"
}

import {
  to = oci_identity_policy.politica_apigw
  id = "ocid1.policy.oc1..aaaaaaaawdoj2vooiwg72lwndd7af4giudntd2zmqfbqisyzs7xbm5sxuoiq"
}

import {
  to = oci_identity_policy.politicas_dr
  id = "ocid1.policy.oc1..aaaaaaaavk66kdxd3cewq4c7isi5idikcjeqftamnt7vnse3afg4vlfejqmq"
}

import {
  to = oci_identity_policy.vnpa_tenancy_policy
  id = "ocid1.policy.oc1..aaaaaaaaackqtfm6norltnhs6k5dwctf56srh6k62l7mkzwbyc5z4ume4m6a"
}

# Budgets
import {
  to = oci_budget_budget.budget_mensual
  id = "ocid1.budget.oc1.iad.amaaaaaaiftoztqarqkazg7v77zgvwo3aeu6xayaxeihqesyxjvrdiz46kjq"
}

import {
  to = oci_budget_alert_rule.budget_mensual_50pct
  id = "budgets/ocid1.budget.oc1.iad.amaaaaaaiftoztqarqkazg7v77zgvwo3aeu6xayaxeihqesyxjvrdiz46kjq/alertRules/ocid1.alertrule.oc1.iad.amaaaaaaiftoztqadvb6mu3xor4qozkax4oc4kftjj6vhz6mlgsswg5yu5aq"
}
