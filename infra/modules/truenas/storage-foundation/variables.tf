variable "pool_name" {
  type = string
}

variable "level1_datasets" {
  description = "Datasets at depth 1 below the pool; names are pool-relative paths. Map keys must be unique across all levels."
  type = map(object({
    name = string
    permissions = optional(object({
      uid  = number
      gid  = number
      mode = string
    }))
    snapshot_policy = optional(object({
      recursive        = bool
      exclude_children = list(string)
      enabled          = bool
      allow_empty      = bool
      lifetime_value   = number
      lifetime_unit    = string
      naming_schema    = string
      schedule         = object({ minute = string, hour = string, dom = string, month = string, dow = string })
    }))
  }))
  default = {}

  validation {
    condition = alltrue([for dataset in values(var.level1_datasets) :
      can(regex("^[^/]+$", dataset.name)) &&
      alltrue([for segment in split("/", dataset.name) : !contains([".", ".."], segment)])
    ])
    error_message = "Level 1 names must have exactly 1 nonempty path segment relative to the pool, without dot segments."
  }

  validation {
    condition     = length(distinct([for dataset in values(var.level1_datasets) : dataset.name])) == length(var.level1_datasets)
    error_message = "Dataset paths must be unique within a level."
  }
}

variable "level2_datasets" {
  description = "Datasets at depth 2 below the pool; names are pool-relative paths. Map keys must be unique across all levels."
  type = map(object({
    name = string
    permissions = optional(object({
      uid  = number
      gid  = number
      mode = string
    }))
    snapshot_policy = optional(object({
      recursive        = bool
      exclude_children = list(string)
      enabled          = bool
      allow_empty      = bool
      lifetime_value   = number
      lifetime_unit    = string
      naming_schema    = string
      schedule         = object({ minute = string, hour = string, dom = string, month = string, dow = string })
    }))
  }))
  default = {}

  validation {
    condition = alltrue([for dataset in values(var.level2_datasets) :
      can(regex("^[^/]+/[^/]+$", dataset.name)) &&
      alltrue([for segment in split("/", dataset.name) : !contains([".", ".."], segment)])
    ])
    error_message = "Level 2 names must have exactly 2 nonempty path segments relative to the pool, without dot segments."
  }

  validation {
    condition     = length(distinct([for dataset in values(var.level2_datasets) : dataset.name])) == length(var.level2_datasets)
    error_message = "Dataset paths must be unique within a level."
  }

  validation {
    condition = alltrue([for dataset in values(var.level2_datasets) :
      contains([for parent in values(var.level1_datasets) : parent.name], dirname(dataset.name))
    ])
    error_message = "Every level 2 dataset must have a parent configured in level 1."
  }
}

variable "level3_datasets" {
  description = "Datasets at depth 3 below the pool; names are pool-relative paths. Map keys must be unique across all levels."
  type = map(object({
    name = string
    permissions = optional(object({
      uid  = number
      gid  = number
      mode = string
    }))
    snapshot_policy = optional(object({
      recursive        = bool
      exclude_children = list(string)
      enabled          = bool
      allow_empty      = bool
      lifetime_value   = number
      lifetime_unit    = string
      naming_schema    = string
      schedule         = object({ minute = string, hour = string, dom = string, month = string, dow = string })
    }))
  }))
  default = {}

  validation {
    condition = length(merge(var.level1_datasets, var.level2_datasets, var.level3_datasets)) == (
      length(var.level1_datasets) + length(var.level2_datasets) + length(var.level3_datasets)
    )
    error_message = "Dataset map keys must be unique across all levels."
  }

  validation {
    condition = alltrue([for dataset in values(var.level3_datasets) :
      can(regex("^[^/]+/[^/]+/[^/]+$", dataset.name)) &&
      alltrue([for segment in split("/", dataset.name) : !contains([".", ".."], segment)])
    ])
    error_message = "Level 3 names must have exactly 3 nonempty path segments relative to the pool, without dot segments."
  }

  validation {
    condition     = length(distinct([for dataset in values(var.level3_datasets) : dataset.name])) == length(var.level3_datasets)
    error_message = "Dataset paths must be unique within a level."
  }

  validation {
    condition = alltrue([for dataset in values(var.level3_datasets) :
      contains([for parent in values(var.level2_datasets) : parent.name], dirname(dataset.name))
    ])
    error_message = "Every level 3 dataset must have a parent configured in level 2."
  }
}

