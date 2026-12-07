# DEV compartment (including DEV/APP and DEV/DB subcompartments).
#
# Current OCI audit status (2026-12-07):
# - 0 networking, compute, storage, database, or serverless resources provisioned.
# - Subcompartments DEV/APP and DEV/DB are managed in terraform/compartments/root.
# - Identity Domain objects (Development domain users/groups/apps) are managed in
#   OCI IAM Identity Domains rather than classic compartment resources.
#
# Add future DEV infrastructure resources in this root module.
