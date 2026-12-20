local function is_private(decl)
  for _, modifier in ipairs(decl.modifiers or {}) do
    if modifier == "private" or modifier == "fileprivate" then return true end
  end
  return false
end

regula.norm {
  id = "published-private-internal",
  description = "Keep `@Published` for state a View observes; a private property is internal state and stays a plain property",
  severity = "warning",
  group = "style",
  check = function(file)
    if not file.text:find("@Published", 1, true) then return end
    for _, decl in ipairs(file.decls) do
      if decl.kind == "var" and file:has_attribute(decl, "@Published") and is_private(decl) then
        file:report {
          start = decl.name_start or decl.start,
          finish = decl.name_finish or decl.finish,
          message = ("Drop `@Published` from private `%s`; no View can observe it."):format(decl.name or "property"),
        }
      end
    end
  end,
  examples = {
    valid = {
      "final class Model {\n  @Published var items: [Int] = []\n  @Published private(set) var isLoading = false\n  private var cache: [Int] = []\n}\n",
    },
    invalid = {
      [[final class Model {
  @Published private var cache: [Int] = []
                         ^^^^^ Drop `@Published` from private `cache`; no View can observe it.
}
]],
    },
  },
}
