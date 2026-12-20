local TYPE_KINDS = { class = true, struct = true, actor = true, enum = true }
local DOUBLES = { "Mock", "Stub", "Fake", "Spy" }

local function is_usecase_double(name)
  for _, double in ipairs(DOUBLES) do
    if name:match("^" .. double .. "%u") and name:match("UseCase$") then return true end
    if name:match("UseCase" .. double .. "$") then return true end
  end
  return false
end

regula.norm {
  id = "no-mock-usecase",
  description = "Test a ViewModel with the real UseCase and a test double of the Repository below it, not with a UseCase double",
  severity = "warning",
  group = "testing",
  include = { "**/*Tests/**/*.swift", "**/Tests/**/*.swift" },
  check = function(file)
    if not file.text:find("UseCase", 1, true) then return end
    for _, decl in ipairs(file.decls) do
      if TYPE_KINDS[decl.kind] and decl.name and is_usecase_double(decl.name) then
        file:report {
          start = decl.name_start or decl.start,
          finish = decl.name_finish or decl.finish,
          message = ("Replace `%s` with the real UseCase over a Repository test double."):format(decl.name),
        }
      end
    end
  end,
  examples = {
    path = "AppTests/ReminderListViewModelTests.swift",
    valid = {
      "final class MockReminderRepository {}\n",
      "struct FetchRemindersUseCase {}\n",
      "final class MockingbirdUseCase {}\n",
    },
    invalid = {
      [[final class MockFetchRemindersUseCase {}
            ^^^^^^^^^^^^^^^^^^^^^^^^^ Replace `MockFetchRemindersUseCase` with the real UseCase over a Repository test double.
]],
      [[struct FetchRemindersUseCaseStub {}
       ^^^^^^^^^^^^^^^^^^^^^^^^^ Replace `FetchRemindersUseCaseStub` with the real UseCase over a Repository test double.
]],
    },
  },
}
