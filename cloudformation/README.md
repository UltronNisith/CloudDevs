# CloudFormation

**Status:** coming next — after Terraform.

## CloudFormation in one sentence

CloudFormation is AWS's own way to write down your cloud setup as code. You describe what you want — servers, networks, databases — in a template file, and AWS creates it all for you, in the right order.

It's the AWS-native cousin of Terraform: same idea ("infrastructure as code"), AWS's own tool, and it works best when everything you build lives on AWS.

## What this folder will cover

- What a CloudFormation template is, in plain words (YAML/JSON, but readable)
- Your first stack: a small piece of AWS, created from a template
- Parameters and outputs, so one template works in more than one place
- Change sets: see what will change *before* it changes
- How it compares with Terraform, and when to pick which

## Why after Terraform?

Terraform and CloudFormation solve the same problem in different ways. Learning Terraform first gives you the general idea; CloudFormation then feels like the same idea, in AWS's own language.
