regula.norm {
  id = "test-body-control-flow",
  description = "Unwrap with `#require` and let a test throw instead of branching on `if let` or catching with `do`/`catch` inside a `@Test` function",
  severity = "warning",
  group = "testing",
  check = function(file)
    if not file.text:find("@Test", 1, true) then return end
    for _, decl in ipairs(file.decls) do
      if decl.kind == "func" and decl.body_start and decl.body_finish and file:has_attribute(decl, "@Test") then
        local tokens = file:code_tokens_between(decl.body_start, decl.body_finish)
        for index, token in ipairs(tokens) do
          local next_token = tokens[index + 1]
          if token.kind == "ident" and token.text == "if" and next_token and (next_token.text == "let" or next_token.text == "var") then
            file:report {
              start = token.start,
              finish = next_token.finish,
              message = "Unwrap with `try #require(...)` instead of `if let` in a test.",
            }
          elseif token.kind == "ident" and token.text == "catch" then
            file:report {
              node = token,
              message = "Let the test throw, or assert with `#expect(throws:)`, instead of catching inside it.",
            }
          end
        end
      end
    end
  end,
  examples = {
    valid = {
      "@Test func load_WithItems_ReturnsThem() throws {\n  let item = try #require(items.first)\n  #expect(item == 1)\n}\n",
      "func helper() {\n  if let value = optional { use(value) }\n}\n",
    },
    invalid = {
      [[@Test func load_WithItems_ReturnsThem() {
  if let item = items.first {
  ^^^^^^ Unwrap with `try #require(...)` instead of `if let` in a test.
    #expect(item == 1)
  }
}
]],
      [[@Test func save_WhenFull_Throws() {
  do {
    try save()
  } catch {
    ^^^^^ Let the test throw, or assert with `#expect(throws:)`, instead of catching inside it.
    #expect(error is FullError)
  }
}
]],
    },
  },
}
