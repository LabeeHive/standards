local default_calls = {
  "Text", "Button", "Label", "Toggle", "Section", "Picker", "Menu", "TextField", "SecureField",
  "LabeledContent", "ContentUnavailableView", "navigationTitle", "help", "alert", "confirmationDialog",
  "accessibilityLabel", "accessibilityHint", "accessibilityValue",
}

local function preview_ranges(code)
  local ranges = {}
  local index = 1
  while index <= #code do
    if code[index].text == "#Preview" then
      local cursor = index + 1
      local parens = 0
      while cursor <= #code do
        local text = code[cursor].text
        if text == "(" then
          parens = parens + 1
        elseif text == ")" then
          parens = parens - 1
        elseif text == "{" and parens == 0 then
          break
        end
        cursor = cursor + 1
      end
      local depth = 0
      local open = cursor
      while cursor <= #code do
        local text = code[cursor].text
        if text == "{" then
          depth = depth + 1
        elseif text == "}" then
          depth = depth - 1
          if depth == 0 then
            break
          end
        end
        cursor = cursor + 1
      end
      if code[open] then
        ranges[#ranges + 1] = { start = code[open].start, finish = code[math.min(cursor, #code)].finish }
      end
      index = cursor
    end
    index = index + 1
  end
  return ranges
end

local function inside(ranges, offset)
  for _, range in ipairs(ranges) do
    if offset >= range.start and offset < range.finish then
      return true
    end
  end
  return false
end

local function has_words(literal)
  local body = literal:gsub("\\%b()", "")
  return body:find("%a") ~= nil
end

regula.norm {
  id = "literal-ui-text",
  description = "Pass user-facing text as `String(localized:defaultValue:)` with a dot-notation key, never as a string literal title, so every string reaches the catalog; a literal with no letter, such as `\"•\"` or `\"\\(count)\"`, and `#Preview` bodies are exempt (option: calls)",
  severity = "warning",
  options = { calls = "strings" },
  setup = function(options)
    local set = {}
    for _, name in ipairs(options.calls or default_calls) do
      set[name] = true
    end
    return set
  end,
  check = function(file, _, calls)
    if not file.text:find("(\"", 1, true) then
      return
    end
    if file.path:find("Tests/", 1, true) then
      return
    end
    local code = file:code_tokens()
    local previews = nil
    for index = 1, #code - 2 do
      local name = code[index]
      local literal = code[index + 2]
      if name.kind == "ident" and calls[name.text] and code[index + 1].text == "("
        and literal.kind == "string" and has_words(literal.text) then
        previews = previews or preview_ranges(code)
        if not inside(previews, literal.start) then
          file:report {
            start = literal.start,
            finish = literal.finish,
            message = ("Localize this `%s` title with `String(localized:defaultValue:)` instead of the literal %s."):format(
              name.text, literal.text),
          }
        end
      end
    end
  end,
  examples = {
    valid = {
      "let v = Text(String(localized: \"comments.title\", defaultValue: \"Comments\"))",
      "let v = Text(verbatim: \"Vigilare\")",
      "let v = Text(\"•\")",
      "let v = Text(\"\\(count)\")",
      "let v = Text(title).help(helpText)",
      "#Preview {\n  Text(\"Sample row\")\n}",
      "let s = composeText(\"pong\")",
    },
    invalid = {
      "let v = Text(\"Comments\")",
      "let v = Button(\"Delete\") { delete() }",
      "let v = Image(name).help(\"Open settings\")",
      "let v = List {}.navigationTitle(\"Reminders\")",
      "let v = Text(\"\\(count) items\")",
    },
  },
}
