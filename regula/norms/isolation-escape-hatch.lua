regula.norm {
  id = "isolation-escape-hatch",
  description = "Make isolation true in the types instead of asserting it with `MainActor.assumeIsolated`, `nonisolated(unsafe)` or `@preconcurrency`",
  severity = "warning",
  group = "safety",
  check = function(file)
    local text = file.text
    if not (text:find("assumeIsolated", 1, true) or text:find("nonisolated", 1, true) or text:find("@preconcurrency", 1, true)) then
      return
    end

    for _, range in ipairs(file:dotted_uses("MainActor.assumeIsolated")) do
      file:report {
        start = range.start,
        finish = range.finish,
        message = "Make the caller `@MainActor` instead of asserting the isolation with `MainActor.assumeIsolated`.",
      }
    end

    local tokens = file:code_tokens()
    for index, token in ipairs(tokens) do
      if token.kind == "attribute" and token.text == "@preconcurrency" then
        file:report {
          node = token,
          message = "Make the declaration `Sendable` or isolate it instead of hiding the check with `@preconcurrency`.",
        }
      elseif token.text == "nonisolated" then
        local open, word = tokens[index + 1], tokens[index + 2]
        if open and open.text == "(" and word and word.text == "unsafe" then
          file:report {
            start = token.start,
            finish = tokens[index + 3] and tokens[index + 3].finish or word.finish,
            message = "Protect this state with a lock, an actor or a `Mutex` instead of `nonisolated(unsafe)`.",
          }
        end
      end
    end
  end,
  examples = {
    valid = {
      "@MainActor\nfunc update() {}\n",
      "nonisolated func describe() -> String { \"\" }\n",
      "let note = \"MainActor.assumeIsolated\"\n",
    },
    invalid = {
      [[func update() {
  MainActor.assumeIsolated {
  ^^^^^^^^^^^^^^^^^^^^^^^^ Make the caller `@MainActor` instead of asserting the isolation with `MainActor.assumeIsolated`.
  }
}
]],
      [[nonisolated(unsafe) var cache: [String: Int] = [:]
^^^^^^^^^^^^^^^^^^^ Protect this state with a lock, an actor or a `Mutex` instead of `nonisolated(unsafe)`.
]],
      [[@preconcurrency import Foo
^^^^^^^^^^^^^^^ Make the declaration `Sendable` or isolate it instead of hiding the check with `@preconcurrency`.
]],
      [[final class Box: @preconcurrency Delegate {}
                 ^^^^^^^^^^^^^^^ Make the declaration `Sendable` or isolate it instead of hiding the check with `@preconcurrency`.
]],
    },
  },
}
