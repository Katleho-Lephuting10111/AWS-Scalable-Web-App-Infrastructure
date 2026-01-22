resource "aws_dynamodb_table" "masakhane_users" {
  name           = "MasakhaneUsers"
  billing_mode   = "PAY_PER_REQUEST"
  hash_key       = "id"

  attribute {
    name = "id"
    type = "S"
  }

  tags = {
    Name = "MasakhaneUsers"
  }
}

resource "aws_dynamodb_table" "masakhane_swipes" {
  name           = "MasakhaneSwipes"
  billing_mode   = "PAY_PER_REQUEST"
  hash_key       = "id"

  attribute {
    name = "id"
    type = "S"
  }

  tags = {
    Name = "MasakhaneSwipes"
  }
}

resource "aws_dynamodb_table" "masakhane_matches" {
  name           = "MasakhaneMatches"
  billing_mode   = "PAY_PER_REQUEST"
  hash_key       = "id"

  attribute {
    name = "id"
    type = "S"
  }

  tags = {
    Name = "MasakhaneMatches"
  }
}