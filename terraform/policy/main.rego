package main

tags_have_key(tags, key) if {
	is_object(tags)
	_ := tags[key]
}

tags_have_key(tags, key) if {
	is_string(tags)
	contains(tags, sprintf("%s ", [key]))
}

tags_have_key(tags, key) if {
	is_string(tags)
	contains(tags, sprintf("%s=", [key]))
}

component_tag_exceptions := {"aws_subnet": "Tier"}

has_component_tag(rtype, tags) if {
	tags_have_key(tags, "Component")
}

has_component_tag(rtype, tags) if {
	tags_have_key(tags, component_tag_exceptions[rtype])
}

deny contains msg if {
	some rtype, name
	block := input.resource[rtype][name][_]
	tags := block.tags
	not has_component_tag(rtype, tags)
	msg := sprintf("%s.%s sets `tags` but is missing a `Component` key (expected merge({ Name = ..., Component = ... }, var.tags)).", [rtype, name])
}

encryption_attribute := {
	"aws_db_instance": "storage_encrypted",
	"aws_ebs_volume": "encrypted",
}

deny contains msg if {
	some rtype, attr in encryption_attribute
	some name
	block := input.resource[rtype][name][_]
	object.get(block, attr, false) != true
	msg := sprintf("%s.%s must set %s = true (encryption at rest).", [rtype, name, attr])
}

imds_resource_types := {"aws_instance", "aws_launch_template"}

deny contains msg if {
	some rtype
	imds_resource_types[rtype]
	some name
	block := input.resource[rtype][name][_]
	opts := block.metadata_options[_]
	object.get(opts, "http_tokens", "") != "required"
	msg := sprintf("%s.%s metadata_options must set http_tokens = \"required\" (enforce IMDSv2).", [rtype, name])
}

project_literals := {"planpal", "planpal", "planpal"}

deny contains msg if {
	block := input.variable.name_prefix[_]
	validation := block.validation[_]
	some literal in project_literals
	contains(validation.condition, literal)
	msg := "variable \"name_prefix\" validation must not hardcode a project literal (e.g. planpal); keep it project-agnostic and validate only as non-empty."
}
