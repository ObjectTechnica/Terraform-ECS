################################################################################
# Application Load Balancer: HTTPS only (HTTP redirects), FIPS + PQ TLS policy
################################################################################

locals {
  create_dns_record = var.route53_zone_id != null && var.domain_name != null

  # Reading the bucket policy output makes the ALB wait until ELB log delivery
  # is allowed; otherwise enabling access logs can fail with Access Denied.
  alb_logs_bucket = module.alb_logs_bucket.s3_bucket_policy != null ? module.alb_logs_bucket.s3_bucket_id : module.alb_logs_bucket.s3_bucket_id
}

module "alb" {
  #checkov:skip=CKV_AWS_2:Port 80 listener only issues a 301 redirect to HTTPS.
  #checkov:skip=CKV_AWS_103:Listener uses ELBSecurityPolicy-TLS13-1-2-*-FIPS-PQ (TLS 1.2 minimum); Checkov's policy list predates it.
  #checkov:skip=CKV_AWS_91:Access and connection logs are enabled through the access_logs/connection_logs inputs.
  #checkov:skip=CKV2_AWS_76:WAF web ACL includes AWSManagedRulesKnownBadInputsRuleSet (Log4j) and is associated through web_acl_arn.
  source  = "terraform-aws-modules/alb/aws"
  version = "10.5.1"

  name               = local.name
  load_balancer_type = "application"
  internal           = var.alb_internal

  vpc_id  = module.vpc.vpc_id
  subnets = var.alb_internal ? module.vpc.private_subnets : module.vpc.public_subnets

  enable_deletion_protection = var.alb_deletion_protection
  drop_invalid_header_fields = true
  desync_mitigation_mode     = "defensive"
  enable_http2               = true
  idle_timeout               = 60

  access_logs = {
    bucket = local.alb_logs_bucket
    prefix = "access"
  }

  connection_logs = {
    bucket = local.alb_logs_bucket
    prefix = "connection"
  }

  # Ingress: 80 (redirect only) and 443 from the allowed CIDRs.
  # Egress: only to the tasks' port inside the VPC.
  security_group_ingress_rules = merge(
    {
      for i, cidr in var.alb_ingress_cidrs : "https_${i}" => {
        description = "HTTPS from ${cidr}"
        from_port   = 443
        to_port     = 443
        ip_protocol = "tcp"
        cidr_ipv4   = cidr
      }
    },
    {
      for i, cidr in var.alb_ingress_cidrs : "http_${i}" => {
        description = "HTTP from ${cidr} (redirected to HTTPS)"
        from_port   = 80
        to_port     = 80
        ip_protocol = "tcp"
        cidr_ipv4   = cidr
      }
    },
  )

  security_group_egress_rules = {
    app = {
      description = "To ECS tasks"
      from_port   = var.container_port
      to_port     = var.container_port
      ip_protocol = "tcp"
      cidr_ipv4   = module.vpc.vpc_cidr_block
    }
  }

  listeners = {
    http = {
      port     = 80
      protocol = "HTTP"

      redirect = {
        port        = "443"
        protocol    = "HTTPS"
        status_code = "HTTP_301"
      }
    }

    https = {
      port            = 443
      protocol        = "HTTPS"
      ssl_policy      = var.alb_ssl_policy
      certificate_arn = var.certificate_arn

      forward = {
        target_group_key = "app"
      }
    }
  }

  target_groups = {
    app = {
      name_prefix                       = "app-"
      protocol                          = "HTTP"
      port                              = var.container_port
      target_type                       = "ip"
      deregistration_delay              = 30
      load_balancing_cross_zone_enabled = true

      health_check = {
        enabled             = true
        path                = var.health_check_path
        port                = "traffic-port"
        protocol            = "HTTP"
        matcher             = "200-399"
        interval            = 15
        timeout             = 5
        healthy_threshold   = 2
        unhealthy_threshold = 3
      }

      # ECS registers task IPs itself.
      create_attachment = false
    }
  }

  route53_records = local.create_dns_record ? {
    alias = {
      zone_id = var.route53_zone_id
      name    = var.domain_name
      type    = "A"
    }
  } : null

  associate_web_acl = var.enable_waf
  web_acl_arn       = var.enable_waf ? aws_wafv2_web_acl.this[0].arn : null
}
