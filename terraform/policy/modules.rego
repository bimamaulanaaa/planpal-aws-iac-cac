package modules

deny contains msg if {
	some provider_name
	input.provider[provider_name]
	msg := sprintf("provider \"%s\" block is not allowed in a module; configure providers in the env layer (modules declare required_providers/configuration_aliases in versions.tf only).", [provider_name])
}
