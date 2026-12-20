local LAYER_SUFFIXES = { "Repository", "RepositoryProtocol", "Service", "ServiceProtocol" }

local function conforms_to_view(decl)
  local inherits = decl.inherits
  if not inherits then return false end
  for name in inherits:gmatch("[%w_%.]+") do
    if name == "View" or name == "SwiftUI.View" then return true end
  end
  return false
end

local function layer_suffix(name)
  for _, suffix in ipairs(LAYER_SUFFIXES) do
    if #name > #suffix and name:sub(-#suffix) == suffix and name:sub(-#suffix, -#suffix):match("%u") then
      return true
    end
  end
  return false
end

regula.norm {
  id = "view-layer-boundary",
  description = "Keep a SwiftUI View on its ViewModel: a View that names a Repository or Service type reaches past the ViewModel and UseCase layers; a caseless enum of pure functions named Service is exempt",
  severity = "warning",
  group = "style",
  check = function(file)
    local text = file.text
    if not (text:find("Repository", 1, true) or text:find("Service", 1, true)) then return end
    for _, decl in ipairs(file.decls) do
      if (decl.kind == "struct" or decl.kind == "extension") and conforms_to_view(decl) and decl.body_start and decl.body_finish then
        for _, token in ipairs(file:code_tokens_between(decl.body_start, decl.body_finish)) do
          if token.kind == "ident" and token.text:match("^%u") and layer_suffix(token.text)
            and file:type_kind(token.text) ~= "enum"
          then
            file:report {
              node = token,
              message = ("Reach `%s` through the ViewModel instead of from the View."):format(token.text),
            }
          end
        end
      end
    end
  end,
  examples = {
    valid = {
      "struct ReminderListView: View {\n  @State var viewModel: ReminderListViewModel\n  var body: some View { Text(viewModel.title) }\n}\n",
      "final class ReminderListViewModel {\n  let repository: ReminderRepositoryProtocol\n}\n",
      "enum GroupingService {\n  static func rows() -> [Int] { [] }\n}\nstruct ListView: View {\n  var body: some View { Text(\"\\(GroupingService.rows().count)\") }\n}\n",
    },
    invalid = {
      [[struct ReminderListView: View {
  let repository: ReminderRepositoryProtocol
                  ^^^^^^^^^^^^^^^^^^^^^^^^^^ Reach `ReminderRepositoryProtocol` through the ViewModel instead of from the View.
  var body: some View { Text("") }
}
]],
      [[struct SettingsView: View {
  var body: some View {
    Button("Sync") { SyncService.shared.run() }
                     ^^^^^^^^^^^ Reach `SyncService` through the ViewModel instead of from the View.
  }
}
]],
    },
  },
}
