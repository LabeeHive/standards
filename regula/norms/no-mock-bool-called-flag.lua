local DEFAULT_PREFIXES = { "Mock", "Spy", "Stub", "Fake" }

local TYPE_KINDS = {
  class = true,
  struct = true,
  actor = true,
  enum = true,
  extension = true,
}

local function trim(text)
  return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function is_test_double_name(name, prefixes)
  if not name then return false end
  for _, prefix in ipairs(prefixes) do
    local len = #prefix
    if name:sub(1, len) == prefix then
      if #name == len then return true end
      local next_char = name:sub(len + 1, len + 1)
      if next_char:match("[%u%d_]") then return true end
    end
  end
  return false
end

local function is_bool_flag(file, decl)
  if decl.type_annotation then
    local ty = trim(decl.type_annotation)
    return ty == "Bool" or ty == "Swift.Bool" or ty == "Bool?" or ty == "Bool!"
  end
  if decl.value_start and decl.value_finish then
    local val = trim(file.text:sub(decl.value_start + 1, decl.value_finish))
    return val == "false" or val == "true"
  end
  return false
end

regula.norm {
  id = "no-mock-bool-called-flag",
  description = "Avoid stored `var *Called: Bool` flags on Mock/Spy/Stub/Fake types; track call counts or recorded arguments instead",
  severity = "warning",
  group = "testing",
  options = {
    prefixes = "strings",
  },
  setup = function(options)
    local raw = (options and options.prefixes) or DEFAULT_PREFIXES
    local seen = {}
    local prefixes = {}
    for _, prefix in ipairs(raw) do
      if type(prefix) == "string" and prefix ~= "" and not seen[prefix] then
        seen[prefix] = true
        prefixes[#prefixes + 1] = prefix
      end
    end
    table.sort(prefixes)
    return { prefixes = prefixes }
  end,
  check = function(file, _, state)
    if not file.text:find("Called", 1, true) then return end

    local any_prefix = false
    for _, prefix in ipairs(state.prefixes) do
      if file.text:find(prefix, 1, true) then
        any_prefix = true
        break
      end
    end
    if not any_prefix then return end

    for _, decl in ipairs(file.decls) do
      if TYPE_KINDS[decl.kind] and is_test_double_name(decl.name, state.prefixes) then
        for _, child in ipairs(file:children(decl)) do
          if child.kind == "var" and not child.computed and child.name and child.name:sub(-6) == "Called" and is_bool_flag(file, child) then
            file:report {
              start = child.name_start or child.start,
              finish = child.name_finish or child.finish,
              message = ("Avoid boolean flag `%s` on test double `%s`; record call count or captured arguments instead."):format(child.name, decl.name),
            }
          end
        end
      end
    end
  end,
  examples = {
    valid = {
      [[final class MockRepository {
  var saveCallCount = 0
  var saveCalled: Bool { saveCallCount > 0 }
}
]],
      [[struct ProductionService {
  var refreshCalled = false
}
]],
      [[final class SpyLogger {
  var eventsCalled: [String] = []
}
]],
    },
    invalid = {
      [[final class MockRepository {
  var saveCalled: Bool = false
      ^^^^^^^^^^ Avoid boolean flag `saveCalled` on test double `MockRepository`; record call count or captured arguments instead.
}
]],
      [[struct FakeStore {
  var deleteCalled = false
      ^^^^^^^^^^^^ Avoid boolean flag `deleteCalled` on test double `FakeStore`; record call count or captured arguments instead.
}
]],
      [[final class SpyClient {
  var fetchCalled: Bool?
      ^^^^^^^^^^^ Avoid boolean flag `fetchCalled` on test double `SpyClient`; record call count or captured arguments instead.
}
]],
    },
  },
}
