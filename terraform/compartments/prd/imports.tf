# Native Terraform import blocks for PRD resources

import {
  to = oci_core_vcn.vcn_prd
  id = "ocid1.vcn.oc1.iad.amaaaaaaiftoztqaeawr2hecdch72v7paq5deoawh7dil3vo7vimn3d2gffa"
}

import {
  to = oci_core_internet_gateway.internet_publico
  id = "ocid1.internetgateway.oc1.iad.aaaaaaaa5i4fdqa4u6c473uxb3hhgwgbiqlpiyfbka4ynazmfck3pucu2rxa"
}

import {
  to = oci_core_route_table.route_table_para_oci
  id = "ocid1.routetable.oc1.iad.aaaaaaaa3seheshfrutsrmjgwjrepauahshnq2snqml2vhmc2sjyoz6idc2q"
}

import {
  to = oci_core_security_list.sl_publico
  id = "ocid1.securitylist.oc1.iad.aaaaaaaarnspls2h5u25tcj3kqh3dgtniobwjraq2efxmw2btxbkijb3ssaa"
}

import {
  to = oci_core_security_list.sl_privado
  id = "ocid1.securitylist.oc1.iad.aaaaaaaaasdxwc2leezv6jeo5hlsiz2tnleg77gyerf5wkplz45pyx7x2goa"
}

import {
  to = oci_core_subnet.sn_pub_01
  id = "ocid1.subnet.oc1.iad.aaaaaaaamkjtbqwugvxffnjymst3xt66cd7fnbrwobwkpomwisgxbhsovkvq"
}

import {
  to = oci_core_subnet.sn_priv_01
  id = "ocid1.subnet.oc1.iad.aaaaaaaazopufehi7tajjpr2p7ujrzmzqt2fsndmnl3horbdjxbglt7uzmdq"
}

import {
  to = oci_objectstorage_bucket.bronze
  id = "n/id39lkzyqahe/b/Bronze"
}

import {
  to = oci_objectstorage_bucket.silver
  id = "n/id39lkzyqahe/b/Silver"
}

import {
  to = oci_identity_policy.network_admin_policy
  id = "ocid1.policy.oc1..aaaaaaaaj33egtcimhyblk4iqtumef2ou7c4s6ubi7okhogcryw7bpcsxcza"
}

import {
  to = oci_identity_policy.policys_on_production
  id = "ocid1.policy.oc1..aaaaaaaasduib4f3qmy4o5kykjyohtzlzzuskfvrynuhiq2d4fcjvdml4oxq"
}
