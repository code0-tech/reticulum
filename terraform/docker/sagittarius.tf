data "docker_registry_image" "sagittarius" {
  count = local.ide_enabled ? 1 : 0
  name  = "${var.image_registry}/sagittarius:${var.image_tag}-${var.image_edition}"
}

resource "docker_image" "sagittarius" {
  count         = local.ide_enabled ? 1 : 0
  name          = data.docker_registry_image.sagittarius[0].name
  pull_triggers = [data.docker_registry_image.sagittarius[0].sha256_digest]
}

resource "docker_container" "sagittarius_rails_web" {
  count = local.ide_enabled ? 1 : 0

  name  = "${var.project_name}-sagittarius-rails-web"
  image = docker_image.sagittarius[0].image_id

  depends_on = [
    docker_container.config_generator,
    docker_container.postgres,
  ]

  networks_advanced {
    name = docker_network.default.name
  }

  env = [
    "INITIAL_ROOT_PASSWORD=${var.initial_root_password}",
    "INITIAL_ROOT_MAIL=${var.initial_root_mail}",
    "INITIAL_RUNTIME_TOKEN=${random_password.initial_runtime_token.result}",
    "SAGITTARIUS_CONFIG_FILES=${join(",", compact([
      "/tmp/generated-configs/sagittarius.sagittarius.yml",
      "/tmp/generated-configs/sagittarius.sagittarius-web.yml",
      var.additional_sagittarius_config != null ? "/tmp/sagittarius.terraform-additional.yml" : null
    ]))}",
  ]

  dynamic "upload" {
    for_each = var.additional_sagittarius_config != null ? [1] : []
    content {
      file = "/tmp/sagittarius.terraform-additional.yml"
      content = var.additional_sagittarius_config
    }
  }

  volumes {
    volume_name    = docker_volume.sagittarius_storage[0].name
    container_path = "/sagittarius/storage"
  }

  volumes {
    volume_name    = docker_volume.generated_configs.name
    container_path = "/tmp/generated-configs"
    read_only      = true
  }

  healthcheck {
    test     = ["CMD-SHELL", "curl --fail http://localhost:3000/health/liveness"]
    interval = "10s"
    timeout  = "5s"
    retries  = 5
  }

  restart = "unless-stopped"

  lifecycle {
    replace_triggered_by = [
      docker_container.config_generator.id
    ]
  }
}

resource "docker_container" "sagittarius_rails_background" {
  count = local.ide_enabled ? 1 : 0

  name  = "${var.project_name}-sagittarius-rails-background"
  image = docker_image.sagittarius[0].image_id

  depends_on = [
    docker_container.config_generator,
    docker_container.sagittarius_rails_web,
  ]

  networks_advanced {
    name = docker_network.default.name
  }

  env = [
    "SAGITTARIUS_CONFIG_FILES=${join(",", compact([
      "/tmp/generated-configs/sagittarius.sagittarius.yml",
      "/tmp/generated-configs/sagittarius.sagittarius-background.yml",
      var.additional_sagittarius_config != null ? "/tmp/sagittarius.terraform-additional.yml" : null
    ]))}",
  ]

  dynamic "upload" {
    for_each = var.additional_sagittarius_config != null ? [1] : []
    content {
      file = "/tmp/sagittarius.terraform-additional.yml"
      content = var.additional_sagittarius_config
    }
  }

  volumes {
    volume_name    = docker_volume.sagittarius_storage[0].name
    container_path = "/sagittarius/storage"
  }

  volumes {
    volume_name    = docker_volume.generated_configs.name
    container_path = "/tmp/generated-configs"
    read_only      = true
  }

  command = ["bundle", "exec", "good_job"]
  restart = "unless-stopped"

  lifecycle {
    replace_triggered_by = [
      docker_container.config_generator.id
    ]
  }
}

resource "docker_container" "sagittarius_grpc" {
  count = local.ide_enabled ? 1 : 0

  name  = "${var.project_name}-sagittarius-grpc"
  image = docker_image.sagittarius[0].image_id

  depends_on = [
    docker_container.config_generator,
    docker_container.sagittarius_rails_web,
  ]

  networks_advanced {
    name = docker_network.default.name
  }

  env = [
    "SAGITTARIUS_CONFIG_FILES=${join(",", compact([
      "/tmp/generated-configs/sagittarius.sagittarius.yml",
      "/tmp/generated-configs/sagittarius.sagittarius-grpc.yml",
      var.additional_sagittarius_config != null ? "/tmp/sagittarius.terraform-additional.yml" : null
    ]))}",
  ]

  dynamic "upload" {
    for_each = var.additional_sagittarius_config != null ? [1] : []
    content {
      file = "/tmp/sagittarius.terraform-additional.yml"
      content = var.additional_sagittarius_config
    }
  }

  volumes {
    volume_name    = docker_volume.sagittarius_storage[0].name
    container_path = "/sagittarius/storage"
  }

  volumes {
    volume_name    = docker_volume.generated_configs.name
    container_path = "/tmp/generated-configs"
    read_only      = true
  }

  command = ["bin/grpc_server"]
  restart = "unless-stopped"

  lifecycle {
    replace_triggered_by = [
      docker_container.config_generator.id
    ]
  }
}

resource "docker_container" "sagittarius_rails_cable" {
  count = local.ide_enabled ? 1 : 0

  name  = "${var.project_name}-sagittarius-rails-cable"
  image = docker_image.sagittarius[0].image_id

  depends_on = [
    docker_container.config_generator,
    docker_container.sagittarius_rails_web,
  ]

  networks_advanced {
    name = docker_network.default.name
  }

  env = [
    "SAGITTARIUS_CONFIG_FILES=${join(",", compact([
      "/tmp/generated-configs/sagittarius.sagittarius.yml",
      "/tmp/generated-configs/sagittarius.sagittarius-cable.yml",
      var.additional_sagittarius_config != null ? "/tmp/sagittarius.terraform-additional.yml" : null
    ]))}",
  ]

  dynamic "upload" {
    for_each = var.additional_sagittarius_config != null ? [1] : []
    content {
      file = "/tmp/sagittarius.terraform-additional.yml"
      content = var.additional_sagittarius_config
    }
  }

  volumes {
    volume_name    = docker_volume.generated_configs.name
    container_path = "/tmp/generated-configs"
    read_only      = true
  }

  command = ["bundle", "exec", "puma", "config.cable.ru"]
  restart = "unless-stopped"

  lifecycle {
    replace_triggered_by = [
      docker_container.config_generator.id
    ]
  }
}
