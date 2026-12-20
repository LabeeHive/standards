local DEFAULT_KEYS = { "APIKey", "ClientToken", "AppID", "Secret" }

local function trim(text)
  return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function is_build_setting_ref(value)
  return value:match("^%$%([%w_.:-]+%)$") ~= nil or value:match("^%${[%w_.:-]+}$") ~= nil
end

local function collect_findings(node, path_prefix, key_set, key_pattern, out)
  if type(node) ~= "table" then return end

  local keys = {}
  local is_array = (#node > 0)
  if is_array then
    for index = 1, #node do
      local child = node[index]
      if type(child) == "table" then
        collect_findings(child, ("%s[%d]"):format(path_prefix, index), key_set, key_pattern, out)
      end
    end
    return
  end

  for key in pairs(node) do
    if type(key) == "string" then
      keys[#keys + 1] = key
    end
  end
  table.sort(keys)

  for _, key in ipairs(keys) do
    local value = node[key]
    local full_path = path_prefix ~= "" and (path_prefix .. "." .. key) or key
    local matches = key_set[key] or (key_pattern ~= nil and regula.match(key_pattern, key))
    if matches and type(value) == "string" then
      local trimmed = trim(value)
      if trimmed ~= "" and not is_build_setting_ref(trimmed) then
        out[#out + 1] = {
          key = full_path,
          message = ("`%s` has a hardcoded string value in Info.plist; reference an Xcode build setting such as `$(%s)` instead."):format(full_path, key:upper()),
        }
      end
    elseif type(value) == "table" then
      collect_findings(value, full_path, key_set, key_pattern, out)
    end
  end
end

regula.norm {
  id = "no-hardcoded-info-plist-secrets",
  description = "Disallow hardcoded non-empty secret values in Info.plist; require Xcode build-setting references ($(...) or ${...})",
  known_problems = {
    "Because regula runs Lua norms per Swift file, narrow `include` in regula.toml to a single anchor file (for example `App.swift`) to avoid duplicate findings across the project.",
    "In `regula test`, all examples share one project root fixture, so `examples.valid` cannot use a separate clean Info.plist; verify clean and missing-file cases with `regula check` against separate fixture directories.",
    "Compound build-setting strings such as `prefix-$(SETTING)` are flagged as hardcoded values.",
  },
  severity = "error",
  group = "safety",
  options = {
    plist = "string",
    keys = "strings",
    key_pattern = "string",
  },
  setup = function(options)
    local plist_path = (options and options.plist) or "Info.plist"
    local plist = regula.read_plist(plist_path)
    if type(plist) ~= "table" then
      return { findings = {} }
    end

    local key_set = {}
    local configured_keys = (options and options.keys) or DEFAULT_KEYS
    for _, key in ipairs(configured_keys) do
      key_set[key] = true
    end

    local key_pattern = nil
    if options and options.key_pattern and options.key_pattern ~= "" then
      key_pattern = options.key_pattern
    end

    local findings = {}
    collect_findings(plist, "", key_set, key_pattern, findings)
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
    invalid = {
      [[import Foundation
^{} `APIKey` has a hardcoded string value in Info.plist; reference an Xcode build setting such as `$(APIKEY)` instead.
struct DemoApp {}
]],
    },
  },
}
