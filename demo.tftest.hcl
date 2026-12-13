run "deploy_full_stack" {
  command = apply

  variables {
    environment = "dev"
  }

  assert {
    condition     = output.service_1_url == "http://localhost:8081"
    error_message = "Service 1 URL is incorrect"
  }

  assert {
    condition     = output.service_2_url == "http://localhost:8082"
    error_message = "Service 2 URL is incorrect"
  }
}
