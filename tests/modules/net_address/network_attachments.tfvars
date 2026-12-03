project_id = "my-project"
network_attachments = {
  gce-0 = {
    subnet_self_link      = "projects/net-host/regions/europe-west8/subnetworks/gce"
    producer_accept_lists = ["my-project"]
  }
  gce-1 = {
    subnet_self_link             = "projects/net-host/regions/europe-west8/subnetworks/gce"
    ignore_producer_accept_lists = true
  }
}
