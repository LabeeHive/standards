local DEFAULT_PREFIXES = { "Mock", "Spy", "Stub", "Fake" }
local TYPE_KINDS = { class = true, struct = true, actor = true }
local TRACKING_SUFFIXES = { "CallCount", "Parameters" }

local function is_double(name, prefixes)
  for _, prefix in ipairs(prefixes) do
    if name:sub(1, #prefix) == prefix and name:sub(#prefix + 1, #prefix + 1):match("%u") then return true end
  end
  return false
end

local function is_tracking(name)
  for _, suffix in ipairs(TRACKING_SUFFIXES) do
    if #name > #suffix and name:sub(-#suffix) == suffix then return true end
  end
  return false
end

local function is_private_set(decl)
  for _, modifier in ipairs(decl.modifiers or {}) do
    if modifier == "private(set)" or modifier == "fileprivate(set)" or modifier == "private" or modifier == "fileprivate" then
      return true
    end
  end
  return false
end

regula.norm {
  id = "mock-tracking-shape",
  description = "Keep a test double's call tracking read-only to the test (`private(set)` on `...CallCount` and `...Parameters`) and assert an exact count instead of `> 0` (option: prefixes)",
  severity = "warning",
  group = "testing",
  include = { "**/*Tests/**/*.swift", "**/Tests/**/*.swift" },
  options = { prefixes = "strings" },
  setup = function(options)
    return { prefixes = options.prefixes or DEFAULT_PREFIXES }
  end,
  check = function(file, _, state)
    local text = file.text
    if not (text:find("CallCount", 1, true) or text:find("Parameters", 1, true)) then return end

    for _, decl in ipairs(file.decls) do
      if TYPE_KINDS[decl.kind] and decl.name and is_double(decl.name, state.prefixes) then
        for _, child in ipairs(file:children(decl)) do
          if child.kind == "var" and not child.computed and not child.static and child.name
            and is_tracking(child.name) and not is_private_set(child)
          then
            file:report {
              start = child.name_start or child.start,
              finish = child.name_finish or child.finish,
              message = ("Make `%s` `private(set)` so only the double records calls."):format(child.name),
            }
          end
        end
      end
    end

    if not text:find("CallCount", 1, true) then return end
    local tokens = file:code_tokens()
    for index, token in ipairs(tokens) do
      if token.kind == "ident" and #token.text > 9 and token.text:sub(-9) == "CallCount" then
        local operator, value = tokens[index + 1], tokens[index + 2]
        if operator and value and ((operator.text == ">" and value.text == "0") or (operator.text == ">=" and value.text == "1")) then
          file:report {
            start = token.start,
            finish = value.finish,
            message = ("Assert the exact number of calls instead of `%s %s %s`."):format(token.text, operator.text, value.text),
          }
        end
      end
    end
  end,
  examples = {
    path = "AppTests/MockRepository.swift",
    valid = {
      "final class MockRepository {\n  private(set) var fetchCallCount = 0\n  private(set) var saveParameters: [Int] = []\n  var stubbedItems: [Int] = []\n}\n",
      "func f() {\n  #expect(mock.fetchCallCount == 1)\n}\n",
      "final class ProductionCounter {\n  var fetchCallCount = 0\n}\n",
    },
    invalid = {
      [[final class MockRepository {
  var fetchCallCount = 0
      ^^^^^^^^^^^^^^ Make `fetchCallCount` `private(set)` so only the double records calls.
}
]],
      [[func f() {
  #expect(mock.fetchCallCount > 0)
               ^^^^^^^^^^^^^^^^^^ Assert the exact number of calls instead of `fetchCallCount > 0`.
}
]],
    },
  },
}
