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

local function is_appstorage_attr_token(file, tok, decl_start)
  if tok.text == "@AppStorage" then return true end
  if tok.text ~= "AppStorage" then return false end
  -- Walk backward skipping whitespace/comments to confirm `@AppStorage` or `@SwiftUI.AppStorage`.
  local function prev_code_token(offset)
    local pos = offset
    while pos > decl_start do
      local i = pos
      while i > decl_start and file.text:sub(i, i):match("%s") do
        i = i - 1
      end
      if i <= decl_start then return nil end
      local prev = file:token_at(i - 1)
      if not prev then return nil end
      if not prev.comment then return prev end
      pos = prev.start
    end
    return nil
  end
  local p1 = prev_code_token(tok.start)
  if not p1 then return false end
  if p1.text == "@" then return true end
  if p1.text == "." then
    local p2 = prev_code_token(p1.start)
    if p2 and p2.text == "@SwiftUI" then return true end
    if p2 and p2.text == "SwiftUI" then
      local p3 = prev_code_token(p2.start)
      return p3 ~= nil and p3.text == "@"
    end
  end
  return false
end

local function appstorage_key_token(file, decl)
  local stop = decl.keyword_start
  if not stop or stop <= decl.start then return nil end
  local search_from = decl.start + 1
  while true do
    local s, e = file.text:find("AppStorage", search_from, true)
    if not s or s > stop then return nil end
    local tok = file:token_at(s - 1)
    if tok and is_appstorage_attr_token(file, tok, decl.start) then
      local open = next_code_token(file, tok.finish)
      if open and open.text == "(" then
        local first = next_code_token(file, open.finish)
        if not first then return nil end
        if first.kind == "string" then
          return first
        end
        if first.kind == "ident" and first.text == "wrappedValue" then
          local colon = next_code_token(file, first.finish)
          if colon and colon.text == ":" then
            local depth = 1
            local angle_depth = 0
            local cur = next_code_token(file, colon.finish)
            while cur do
              if cur.text == "(" or cur.text == "[" or cur.text == "{" then
                depth = depth + 1
              elseif cur.text == ")" or cur.text == "]" or cur.text == "}" then
                depth = depth - 1
                if depth == 0 then return nil end
              elseif cur.text == "<" then
                angle_depth = angle_depth + 1
              elseif cur.text:match("^>+$") then
                angle_depth = math.max(0, angle_depth - #cur.text)
              elseif cur.text == "," and depth == 1 and angle_depth == 0 then
                local key_tok = next_code_token(file, cur.finish)
                if key_tok and key_tok.kind == "string" then
                  return key_tok
                end
                return nil
              end
              cur = next_code_token(file, cur.finish)
            end
          end
        end
      end
      return nil
    end
    search_from = e + 1
  end
end

regula.norm {
  id = "no-literal-appstorage-key",
  description = "Avoid string literals as keys in `@AppStorage(...)`; use centralized key constants",
  severity = "warning",
  group = "style",
  check = function(file)
    if not file.text:find("AppStorage", 1, true) then return end

    for _, decl in ipairs(file.decls) do
      if file:has_attribute(decl, "@AppStorage")
        or file:has_attribute(decl, "@SwiftUI.AppStorage")
        or file:has_attribute(decl, "@SwiftUI")
      then
        local key_tok = appstorage_key_token(file, decl)
        if key_tok then
          file:report {
            node = key_tok,
            message = "Use a centralized key constant instead of a string literal in `@AppStorage`.",
          }
        end
      end
    end
  end,
  examples = {
    valid = {
      [[enum StorageKeys {
  static let theme = "app.theme"
}
@propertyWrapper
struct AppStorage<Value> {
  var wrappedValue: Value
  init(wrappedValue: Value, _ key: String) { self.wrappedValue = wrappedValue }
}
struct SettingsView {
  @AppStorage(wrappedValue: "light", StorageKeys.theme) var theme: String
}
]],
      [[func note() {
  _ = "@AppStorage(\"ignored\")"
}
]],
    },
    invalid = {
      [[@propertyWrapper
struct AppStorage<Value> {
  var wrappedValue: Value
  init(_ key: String) { fatalError() }
}
struct SettingsView {
  @AppStorage("app.theme") var theme: String?
              ^^^^^^^^^^^ Use a centralized key constant instead of a string literal in `@AppStorage`.
}
]],
      [[@propertyWrapper
struct AppStorage<Value> {
  var wrappedValue: Value
  init(wrappedValue: Value, _ key: String) { self.wrappedValue = wrappedValue }
}
struct SettingsView {
  @AppStorage(wrappedValue: false, "onboarding.done") var done: Bool
                                   ^^^^^^^^^^^^^^^^^ Use a centralized key constant instead of a string literal in `@AppStorage`.
}
]],
      [[@propertyWrapper
struct AppStorage<Value> {
  var wrappedValue: Value
  init(wrappedValue: Value, _ key: String) { self.wrappedValue = wrappedValue }
}
struct Pair<A, B> {
  init(_ a: A, _ b: B) {}
}
struct SettingsView {
  @SwiftUI.AppStorage(wrappedValue: Pair<Int, Int>(1, 2), "pair.key") var pair: Pair<Int, Int>
                                                          ^^^^^^^^^^ Use a centralized key constant instead of a string literal in `@AppStorage`.
}
]],
    },
  },
}
