resource "null_resource" "network" {

  triggers = {
    timestamp = timestamp()
  }

}