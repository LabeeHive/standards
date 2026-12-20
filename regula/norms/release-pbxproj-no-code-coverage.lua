local REQUIRED_SETTINGS = {
  "ENABLE_CODE_COVERAGE",
  "CLANG_COVERAGE_MAPPING",
}

local function release_settings_from_list(objects, list_id)
  if type(list_id) ~= "string" then return nil end
  local list = objects[list_id]
  if type(list) ~= "table" or type(list.buildConfigurations) ~= "table" then return nil end
  for _, cfg_id in ipairs(list.buildConfigurations) do
    local cfg = objects[cfg_id]
    if type(cfg) == "table" and cfg.isa == "XCBuildConfiguration" and cfg.name == "Release" then
      return type(cfg.buildSettings) == "table" and cfg.buildSettings or {}
    end
  end
  return nil
end

local function release_configs_in_list(objects, list_id)
  local out = {}
  if type(list_id) ~= "string" then return out end
  local list = objects[list_id]
  if type(list) ~= "table" or type(list.buildConfigurations) ~= "table" then return out end
  for _, cfg_id in ipairs(list.buildConfigurations) do
    local cfg = objects[cfg_id]
    if type(cfg) == "table" and cfg.isa == "XCBuildConfiguration" and cfg.name == "Release" then
      out[#out + 1] = cfg_id
    end
  end
  return out
end

regula.norm {
  id = "release-pbxproj-no-code-coverage",
  description = "Ensure Release XCBuildConfiguration entries in a configured project.pbxproj explicitly disable ENABLE_CODE_COVERAGE and CLANG_COVERAGE_MAPPING (option: pbxproj; inactive until pbxproj is configured)",
  known_problems = {
    "`.xcscheme` XML files use `<Scheme>` rather than `<plist>` and cannot be read by `regula.read_plist()`. Check scheme-level code coverage settings separately if needed.",
    "Because regula runs Lua norms per Swift file, narrow `include` in regula.toml to a single anchor Swift file (for example `App.swift`) to avoid per-file duplicate reports.",
    "Only literal `buildSettings` entries inside `project.pbxproj` are inspected; values inherited via `.xcconfig` files are not resolved.",
  },
  severity = "error",
  group = "safety",
  options = {
    pbxproj = "string",
  },
  setup = function(options)
    local pbxproj_path = options and options.pbxproj
    if type(pbxproj_path) ~= "string" or pbxproj_path == "" then
      return { findings = {} }
    end

    local doc = regula.read_plist(pbxproj_path)
    if type(doc) ~= "table" or type(doc.objects) ~= "table" then
      return { findings = {} }
    end

    local objects = doc.objects
    local project_release_settings = nil
    local root_obj = type(doc.rootObject) == "string" and objects[doc.rootObject] or nil
    if type(root_obj) == "table" and root_obj.isa == "PBXProject" then
      project_release_settings = release_settings_from_list(objects, root_obj.buildConfigurationList)
    else
      for _, obj in pairs(objects) do
        if type(obj) == "table" and obj.isa == "PBXProject" then
          project_release_settings = release_settings_from_list(objects, obj.buildConfigurationList)
          if project_release_settings ~= nil then break end
        end
      end
    end

    local target_parent = {}
    for _, obj in pairs(objects) do
      if type(obj) == "table" and obj.isa == "PBXNativeTarget" then
        for _, cfg_id in ipairs(release_configs_in_list(objects, obj.buildConfigurationList)) do
          if project_release_settings ~= nil then
            target_parent[cfg_id] = project_release_settings
          end
        end
      end
    end

    local object_ids = {}
    for id, obj in pairs(objects) do
      if type(id) == "string" and type(obj) == "table" and obj.isa == "XCBuildConfiguration" and obj.name == "Release" then
        object_ids[#object_ids + 1] = id
      end
    end
    table.sort(object_ids)

    local findings = {}
    for _, id in ipairs(object_ids) do
      local obj = objects[id]
      local settings = type(obj.buildSettings) == "table" and obj.buildSettings or {}
      local parent = target_parent[id]
      for _, key in ipairs(REQUIRED_SETTINGS) do
        local value = settings[key]
        if value == nil and parent ~= nil then
          value = parent[key]
        end
        if value ~= "NO" then
          local shown = value == nil and "unset" or tostring(value)
          findings[#findings + 1] = {
            message = ("Release build configuration `%s` has `%s = %s` in `%s`; set it to `NO`."):format(id, key, shown, pbxproj_path),
          }
        end
      end
    end
    return { findings = findings }
  end,
  check = function(file, _, state)
    if not state or #state.findings == 0 then return end
    for _, finding in ipairs(state.findings) do
      file:report {
        start = 0,
        finish = 0,
        message = finding.message,
      }
    end
  end,
  examples = {
    valid = {
      [[import Foundation
struct DemoApp {}
]],
    },
  },
}
