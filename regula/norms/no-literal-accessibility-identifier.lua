regula.norm {
  id = "no-literal-accessibility-identifier",
  description = "Avoid string literals in `.accessibilityIdentifier(...)`; use a centralized constant instead (option: namespace)",
  severity = "warning",
  group = "style",
  options = {
    namespace = "string",
  },
  setup = function(opts)
    local ns = opts and opts.namespace
    if type(ns) == "string" and ns ~= "" then
      return {
        message = ("Use a centralized `%s.*` constant instead of a string literal in `.accessibilityIdentifier(...)`."):format(ns),
      }
    end
    return {
      message = "Use a centralized constant instead of a string literal in `.accessibilityIdentifier(...)`.",
    }
  end,
  check = function(file, _, state)
    if not file.text:find("accessibilityIdentifier", 1, true) then return end

    local message = (state and state.message)
      or "Use a centralized constant instead of a string literal in `.accessibilityIdentifier(...)`."
    for _, call in ipairs(file:exprs("call")) do
      local callee = call.callee
      if callee and callee.kind == "member" and callee.member == "accessibilityIdentifier" then
        local first = call.args and call.args[1]
        if first and first.label == nil and first.expr and first.expr.kind == "literal" and first.expr.literal_kind == "string" then
          file:report {
            start = first.expr.start,
            finish = first.expr.finish,
            message = message,
          }
        end
      end
    end
  end,
  examples = {
    valid = {
      [[enum AccessibilityIdentifiers {
  static let saveButton = "save-button"
}
struct ViewStub {
  func accessibilityIdentifier(_ id: String) {}
  func configure() {
    accessibilityIdentifier(AccessibilityIdentifiers.saveButton)
  }
}
]],
      [[struct ViewStub {
  func accessibilityIdentifier(_ id: String) {}
  func configure(_ stub: ViewStub, id: String) {
    stub.accessibilityIdentifier(id)
  }
}
]],
      [[struct LabelStub {
  func configure() {
    _ = "accessibilityIdentifier(\"ignored\")"
  }
}
]],
    },
    invalid = {
      [[struct ViewStub {
  func accessibilityIdentifier(_ id: String) {}
  func configure(_ stub: ViewStub) {
    stub.accessibilityIdentifier("save-button")
                                 ^^^^^^^^^^^^^ Use a centralized constant instead of a string literal in `.accessibilityIdentifier(...)`.
  }
}
]],
      [[struct ViewStub {
  func accessibilityIdentifier(_ id: String) {}
  func configure(_ stub: ViewStub, index: Int) {
    stub.accessibilityIdentifier("row-\(index)")
                                 ^^^^^^^^^^^^^^ Use a centralized constant instead of a string literal in `.accessibilityIdentifier(...)`.
  }
}
]],
    },
  },
}
