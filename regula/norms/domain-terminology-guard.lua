regula.norm {
  id = "domain-terminology-guard",
  description = "Flag configured legacy domain terms in declaration names and comments (options: forbidden, replacement; inactive until forbidden is configured)",
  severity = "warning",
  group = "naming",
  options = {
    forbidden = "strings",
    replacement = "string",
  },
  setup = function(options)
    local raw = options and options.forbidden
    if type(raw) ~= "table" or #raw == 0 then
      return { terms = {}, hint = "" }
    end

    local seen = {}
    local terms = {}
    for _, term in ipairs(raw) do
      if type(term) == "string" and term ~= "" and not seen[term] then
        seen[term] = true
        terms[#terms + 1] = term
      end
    end
    table.sort(terms)

    local hint = ""
    if type(options.replacement) == "string" and options.replacement ~= "" then
      hint = (" Use `%s` instead."):format(options.replacement)
    end
    return { terms = terms, hint = hint }
  end,
  check = function(file, _, state)
    if not state or #state.terms == 0 then return end

    local present = {}
    for _, term in ipairs(state.terms) do
      if file.text:find(term, 1, true) then
        present[#present + 1] = term
      end
    end
    if #present == 0 then return end

    for _, decl in ipairs(file.decls) do
      local name = decl.name
      if name then
        for _, term in ipairs(present) do
          if name:find(term, 1, true) then
            file:report {
              start = decl.name_start or decl.start,
              finish = decl.name_finish or decl.finish,
              message = ("Avoid legacy domain term `%s` in declaration name `%s`.%s"):format(term, name, state.hint),
            }
          end
        end
      end
    end

    for _, token in ipairs(file:comments()) do
      for _, term in ipairs(present) do
        local pos = 1
        while true do
          local s, e = token.text:find(term, pos, true)
          if not s then break end
          file:report {
            start = token.start + s - 1,
            finish = token.start + e,
            message = ("Avoid legacy domain term `%s` in comments.%s"):format(term, state.hint),
          }
          pos = e + 1
        end
      end
    end
  end,
  examples = {
    valid = {
      [[struct ActiveItem {
  let workspaceName = "main"
}
]],
    },
  },
}
