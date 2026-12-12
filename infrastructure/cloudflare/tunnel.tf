# Public app ingress is temporarily disabled while vulnerabilities are reviewed.
# resource "cloudflare_dns_record" "apps" {
#   for_each = local.hostnames
#
#   zone_id = local.zone_id
#   name    = each.key
#   type    = "CNAME"
#   content = "${cloudflare_zero_trust_tunnel_cloudflared.homelab.id}.cfargotunnel.com"
#   proxied = true
#   ttl     = 1
# }

resource "cloudflare_dns_record" "private_apps" {
  # Explicit records for public apps take precedence over this wildcard.
  zone_id = local.zone_id
  name    = "*.${local.domain}"
  type    = "A"
  content = "10.100.0.12"
  proxied = false
  ttl     = 300
}

resource "cloudflare_zero_trust_tunnel_cloudflared" "homelab" {
  account_id = local.account_id
  name       = "homelab"
  config_src = "cloudflare"

  # The provider retains this optional field even though it is not configured.
  lifecycle {
    ignore_changes = [tunnel_secret]
  }
}

resource "cloudflare_zero_trust_tunnel_cloudflared_config" "homelab" {
  account_id = local.account_id
  tunnel_id  = cloudflare_zero_trust_tunnel_cloudflared.homelab.id

  config = {
    ingress = concat([
      # Uncomment with the public DNS records to restore public ingress.
      # for hostname in local.hostnames : {
      #   hostname = hostname
      #   service  = "https://traefik.homelab.internal:443"
      #   origin_request = {
      #     origin_server_name = local.domain
      #   }
      # }
      ], [
      {
        service = "http_status:404"
      },
    ])
  }
}
