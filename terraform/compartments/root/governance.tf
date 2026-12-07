# Monthly spend budget and alert rule targeting OCI-AA-DEMOS

resource "oci_budget_budget" "budget_mensual" {
  compartment_id                        = var.tenancy_ocid
  display_name                          = "Budget_Mensual"
  description                           = "Para q no me coman la TC xd"
  amount                                = 15
  reset_period                          = "MONTHLY"
  processing_period_type                = "MONTH"
  budget_processing_period_start_offset = 1
  target_type                           = "COMPARTMENT"
  targets                               = [oci_identity_compartment.oci_aa_demos.id]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_budget_alert_rule" "budget_mensual_50pct" {
  budget_id      = oci_budget_budget.budget_mensual.id
  display_name   = "alertrule20260926140856"
  type           = "ACTUAL"
  threshold      = 50
  threshold_type = "PERCENTAGE"
  recipients     = var.budget_alert_recipients
  message        = "Te pasaste el 50% o sea 5 cocos, revisa q carambolas esta consumiendo"

  lifecycle {
    ignore_changes = [
      recipients,
      defined_tags["Oracle-Tags.CreatedBy"],
      defined_tags["Oracle-Tags.CreatedOn"],
    ]
  }
}
