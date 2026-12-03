automation = {
  outputs_bucket = "fast2-prod-iac-core-outputs"
}
prefix = "test"
billing_account = {
  id = "000000-111111-222222"
}
factories_config = {
  dataset = "data-output-files"
}
folder_ids = {
  teams = "folders/1234567890"
}
host_project_ids = {
  prod = "test-net-prod-0"
}
kms_keys = {
  ew1-default = "projects/test-sec-0/locations/europe-west1/keyRings/default/cryptoKeys/default"
}
organization = {
  domain      = "fast.example.com"
  id          = 123456789012
  customer_id = "C00000000"
}
service_accounts = {
  "iac-0/iac-pf-rw" = "test-prod-iac-pf-rw@test-iac-0.iam.gserviceaccount.com"
}
storage_buckets = {
  "iac-0/iac-outputs"     = "test-iac-0-outputs"
  "iac-0/iac-stage-state" = "test-iac-0-stage-state"
}
subnet_self_links = {
  prod-spoke-0 = {
    "europe-west1/ew1-default" = "https://www.googleapis.com/compute/v1/projects/test-net-prod-0/regions/europe-west1/subnetworks/ew1-default"
  }
}
vpc_self_links = {
  prod-spoke-0 = "https://www.googleapis.com/compute/v1/projects/test-net-prod-0/global/networks/prod-spoke-0"
}
