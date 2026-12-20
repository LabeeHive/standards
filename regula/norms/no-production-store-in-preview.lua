local function next_code_token(file, offset)
  local pos = offset
  while true do
    local at = file.text:find("%S", pos + 1)
    if not at then return nil end
    local token = file:token_at(at - 1)
    if not token then return nil end
    if not token.comment then return token end
    pos = token.finish
  end
end

local function preview_ranges(file)
  local ranges = {}
  local from = 1
  while true do
    local s, e = file.text:find("#Preview", from, true)
    if not s then break end
    local tok = file:token_at(s - 1)
    if tok and tok.kind == "pound" and tok.text == "#Preview" then
      local cur = next_code_token(file, tok.finish)
      if cur and cur.text == "(" then
        local paren_depth = 1
        cur = next_code_token(file, cur.finish)
        while cur and paren_depth > 0 do
          if cur.text == "(" then
            paren_depth = paren_depth + 1
          elseif cur.text == ")" then
            paren_depth = paren_depth - 1
          end
          cur = next_code_token(file, cur.finish)
        end
      end
      if cur and cur.text == "{" then
        local start = cur.start
        local brace_depth = 1
        local pos = cur.finish
        while true do
          local next_brace = file.text:find("[{}]", pos + 1)
          if not next_brace then break end
          local btok = file:token_at(next_brace - 1)
          if btok and btok.kind == "punct" then
            if btok.text == "{" then
              brace_depth = brace_depth + 1
            elseif btok.text == "}" then
              brace_depth = brace_depth - 1
              if brace_depth == 0 then
                ranges[#ranges + 1] = { start = start, finish = btok.finish }
                break
              end
            end
            pos = btok.finish
          elseif btok then
            pos = btok.finish
          else
            pos = next_brace
          end
        end
      end
    end
    from = e + 1
  end
  return ranges
end

local function type_name_of(expr)
  if not expr then return nil end
  if expr.kind == "ref" then
    return expr.name
  end
  if expr.kind == "generic" then
    return type_name_of(expr.expr)
  end
  if expr.kind == "member" then
    return expr.member
  end
  return nil
end

local function constructed_type(callee)
  if not callee then return nil end
  if callee.kind == "ref" then
    return callee.name
  end
  if callee.kind == "generic" then
    return constructed_type(callee.expr)
  end
  if callee.kind == "member" then
    if callee.member == "init" or callee.member == "live" then
      return type_name_of(callee.base)
    end
    return callee.member
  end
  return nil
end

regula.norm {
  id = "no-production-store-in-preview",
  description = "Avoid constructing configured production store or monitor types directly inside `#Preview` blocks (option: types; inactive until types is configured)",
  known_problems = {
    "Top-level `#Preview { ... }` blocks are parsed by `regula` as `MacroExpansion` declarations rather than `MacroExpansionExpr` expressions, so `file:exprs(\"macro\")` does not return them. This norm locates `#Preview` spans via `file.text:find` + `file:token_at` without materializing `file.tokens`.",
  },
  severity = "warning",
  group = "testing",
  options = {
    types = "strings",
  },
  setup = function(options)
    local configured = options and options.types
    if type(configured) ~= "table" or #configured == 0 then
      return { type_set = {}, type_names = {} }
    end

    local type_set = {}
    local type_names = {}
    for _, name in ipairs(configured) do
      if type(name) == "string" and name ~= "" and not type_set[name] then
        type_set[name] = true
        type_names[#type_names + 1] = name
      end
    end
    table.sort(type_names)
    return { type_set = type_set, type_names = type_names }
  end,
  check = function(file, _, state)
    if not state or #state.type_names == 0 then return end
    if not file.text:find("#Preview", 1, true) then return end

    local any_type = false
    for _, name in ipairs(state.type_names) do
      if file.text:find(name, 1, true) then
        any_type = true
        break
      end
    end
    if not any_type then return end

    local previews = preview_ranges(file)
    if #previews == 0 then return end

    for _, call in ipairs(file:exprs("call")) do
      local type_name = constructed_type(call.callee)
      if type_name and state.type_set[type_name] then
        for _, preview in ipairs(previews) do
          if call.start >= preview.start and call.finish <= preview.finish then
            file:report {
              start = call.start,
              finish = call.finish,
              message = ("Avoid constructing production type `%s` inside `#Preview`; inject a stub or preview double instead."):format(type_name),
            }
            break
          end
        end
      end
    end

    for _, expr in ipairs(file:exprs("member")) do
      if expr.member == "shared" then
        local type_name = type_name_of(expr.base)
        if type_name and state.type_set[type_name] then
          for _, preview in ipairs(previews) do
            if expr.start >= preview.start and expr.finish <= preview.finish then
              file:report {
                start = expr.start,
                finish = expr.finish,
                message = ("Avoid referencing production singleton `%s.shared` inside `#Preview`; inject a stub or preview double instead."):format(type_name),
              }
              break
            end
          end
        end
      end
    end
  end,
  examples = {
    valid = {
      [[struct PreviewAppStore {}
#Preview {
  _ = PreviewAppStore()
}
]],
    },
  },
}
