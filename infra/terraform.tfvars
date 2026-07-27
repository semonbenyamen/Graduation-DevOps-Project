aws_region   = "eu-central-1"
project_name = "track-system"
environment  = "dev"

vpc_cidr = "10.0.0.0/16"

public_subnet_cidrs = [
  "10.0.1.0/24",
  "10.0.2.0/24"
]

private_subnet_cidrs = [
  "10.0.11.0/24",
  "10.0.12.0/24"
]

db_name              = "LeaveTrackDB"
db_username          = "trackadmin"
db_instance_class    = "db.t3.micro"
db_allocated_storage = 20

eks_node_instance_type = "t3.medium"
eks_desired_nodes      = 2
eks_min_nodes          = 2
eks_max_nodes          = 3

# Route 53 is disabled until a real AWS account,
# domain name, and Application Load Balancer are available.
enable_route53 = false