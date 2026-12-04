resource "aws_vpc" "test" {
  cidr_block = "10.20.0.0/16"

  tags = {
    Name      = "${var.name}-vpc"
    Component = "test"
  }
}

resource "aws_subnet" "test" {
  vpc_id            = aws_vpc.test.id
  cidr_block        = "10.20.1.0/24"
  availability_zone = "${var.region}a"

  tags = {
    Name      = "${var.name}-subnet"
    Component = "test"
  }
}

resource "aws_security_group" "test" {
  name        = "${var.name}-sg"
  description = "Throwaway security group for the ec2 module integration test. No rules are needed for an instance to launch."
  vpc_id      = aws_vpc.test.id

  tags = {
    Name      = "${var.name}-sg"
    Component = "test"
  }
}
