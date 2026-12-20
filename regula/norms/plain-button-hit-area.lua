local DEFAULT_STYLES = {
  plain = true,
  borderless = true,
  PlainButtonStyle = true,
  BorderlessButtonStyle = true,
}

local function unquote(ident)
  if not ident then return nil end
  return ident:gsub("^`", ""):gsub("`$", "")
end

local function slice(file, expr)
  if not expr or not expr.start or not expr.finish then return "" end
  return file.text:sub(expr.start + 1, expr.finish)
end

local function is_plain_style_expr(expr, styles)
  if not expr then return false end
  if expr.kind == "member" then
    local name = unquote(expr.member)
    return name ~= nil and name ~= "init" and styles[name] == true
  end
  if expr.kind == "call" and expr.callee then
    local callee = expr.callee
    if callee.kind == "ref" then
      return styles[unquote(callee.name)] == true
    end
    if callee.kind == "member" then
      return styles[unquote(callee.member)] == true
    end
  end
  if expr.kind == "ref" then
    return styles[unquote(expr.name)] == true
  end
  return false
end

local function is_button_call(expr)
  if not expr or expr.kind ~= "call" or not expr.callee then return false end
  local callee = expr.callee
  if callee.kind == "ref" then
    return unquote(callee.name) == "Button"
  end
  if callee.kind == "member" then
    return unquote(callee.member) == "Button"
  end
  return false
end

local function inward_modifier_chain(expr)
  local chain = {}
  local cur = expr
  while cur and cur.kind == "call" and cur.callee and cur.callee.kind == "member" and cur.callee.base do
    table.insert(chain, 1, { call = cur, name = unquote(cur.callee.member) })
    cur = cur.callee.base
  end
  return cur, chain
end

local function full_modifier_chain(all_exprs, style_call)
  local base, chain = inward_modifier_chain(style_call)

  local outer = style_call
  while outer and outer.parent do
    local p = all_exprs[outer.parent]
    if p and p.kind == "member" and p.base == outer and p.parent then
      local c = all_exprs[p.parent]
      if c and c.kind == "call" and c.callee == p then
        chain[#chain + 1] = { call = c, name = unquote(p.member) }
        outer = c
      else
        break
      end
    else
      break
    end
  end

  return base, chain
end

local function is_transparent_bg_text(text)
  return text:find("%.clear") ~= nil or text:find("EmptyView") ~= nil or text:find("%.opacity%s*%(%s*0") ~= nil
end

local function has_opaque_background(file, call)
  local first = call.args and call.args[1]
  if not first or not first.expr then
    return true
  end
  return not is_transparent_bg_text(slice(file, first.expr))
end

local function chain_has_hit_area(file, chain)
  for _, step in ipairs(chain) do
    if step.name == "contentShape" then
      return true
    end
    if step.name == "background" and has_opaque_background(file, step.call) then
      return true
    end
  end
  return false
end

local function text_has_hit_area(text)
  if text:find("%.contentShape%s*%(") then
    return true
  end
  for bg in text:gmatch("%.background%s*(%b())") do
    if not is_transparent_bg_text(bg) then
      return true
    end
  end
  for bg in text:gmatch("%.background%s*(%b{})") do
    if not is_transparent_bg_text(bg) then
      return true
    end
  end
  return false
end

local function button_label_expr(base)
  local args = base.args
  if not args then return nil end

  local action_arg = nil
  local last_closure = nil
  local closure_count = 0

  for _, arg in ipairs(args) do
    if arg.label == "label" and arg.expr then
      return arg.expr
    end
    if arg.label == "action" then
      action_arg = arg
    elseif arg.expr and arg.expr.kind == "closure" then
      closure_count = closure_count + 1
      last_closure = arg.expr
    end
  end

  if action_arg ~= nil and last_closure ~= nil then
    return last_closure
  end
  if closure_count >= 2 then
    return last_closure
  end
  return nil
end

local function build_children_map(all_exprs)
  local children = {}
  for _, expr in ipairs(all_exprs) do
    local pid = expr.parent
    if pid then
      local list = children[pid]
      if not list then
        list = {}
        children[pid] = list
      end
      list[#list + 1] = expr
    end
  end
  return children
end

local function build_covered_helpers(file)
  local helpers = {}
  local covered = {}

  for _, decl in ipairs(file.decls) do
    local name = decl.name and unquote(decl.name) or nil
    if name and name ~= "body" and (decl.kind == "var" or decl.kind == "func" or decl.kind == "struct") then
      local body = file.text:sub(decl.start + 1, decl.finish)
      helpers[#helpers + 1] = { name = name, body = body }
      if text_has_hit_area(body) then
        covered[name] = true
      end
    end
  end

  for _ = 1, 3 do
    local changed = false
    for _, helper in ipairs(helpers) do
      if not covered[helper.name] then
        for target in pairs(covered) do
          if helper.body:find("%f[%w_]" .. target .. "%f[^%w_]") then
            covered[helper.name] = true
            changed = true
            break
          end
        end
      end
    end
    if not changed then break end
  end

  return covered
end

local function root_helper_name(base)
  if not base then return nil end
  if base.kind == "ref" then
    return unquote(base.name)
  end
  if base.kind == "member" then
    return unquote(base.member)
  end
  if base.kind == "call" and base.callee then
    if base.callee.kind == "ref" then
      return unquote(base.callee.name)
    end
    if base.callee.kind == "member" then
      return unquote(base.callee.member)
    end
  end
  return nil
end

local function root_expr_covered(file, children_map, expr, get_covered_helpers)
  if not expr then return false end
  if expr.kind == "paren" then
    local kids = children_map[expr.index]
    return kids ~= nil and #kids == 1 and root_expr_covered(file, children_map, kids[1], get_covered_helpers)
  end
  if expr.kind == "if" or expr.kind == "switch" then
    local kids = children_map[expr.index]
    if not kids or #kids == 0 then return false end
    local found_branch = false
    for _, kid in ipairs(kids) do
      if kid.kind == "closure" then
        found_branch = true
        if not root_expr_covered(file, children_map, kid, get_covered_helpers) then
          return false
        end
      end
    end
    return found_branch
  end

  local base, chain = inward_modifier_chain(expr)
  if chain_has_hit_area(file, chain) then
    return true
  end

  local helper_name = root_helper_name(base)
  if helper_name then
    local covered = get_covered_helpers()
    if covered[helper_name] then
      return true
    end
  end
  return false
end

local function direct_roots_in(all_exprs, container)
  local candidates = {}
  local cstart, cfinish = container.start, container.finish
  for _, expr in ipairs(all_exprs) do
    if expr.index ~= container.index
      and expr.start > cstart
      and expr.finish < cfinish
      and (expr.parent == nil or expr.parent == container.index)
    then
      candidates[#candidates + 1] = expr
    end
  end

  local roots = {}
  for i, expr in ipairs(candidates) do
    local nested = false
    for j, other in ipairs(candidates) do
      if i ~= j and other.start <= expr.start and expr.finish <= other.finish
        and (other.start < expr.start or expr.finish < other.finish)
      then
        nested = true
        break
      end
    end
    if not nested then
      roots[#roots + 1] = expr
    end
  end
  return roots
end

local function label_closure_covered(file, all_exprs, children_map, label_expr, get_covered_helpers)
  if not label_expr then return false end
  local roots = direct_roots_in(all_exprs, label_expr)
  if #roots == 0 then
    return false
  end
  for _, root in ipairs(roots) do
    if not root_expr_covered(file, children_map, root, get_covered_helpers) then
      return false
    end
  end
  return true
end

regula.norm {
  id = "plain-button-hit-area",
  description = "Give buttons styled with a configured plain style (option: styles) a `.contentShape` or non-clear `.background` on the button or its root label view so taps register across the full target",
  severity = "warning",
  group = "safety",
  options = {
    styles = "strings",
  },
  setup = function(opts)
    local configured = opts and opts.styles
    if type(configured) == "table" and #configured > 0 then
      local map = {}
      for _, name in ipairs(configured) do
        map[name] = true
      end
      return { styles = map }
    end
    return { styles = DEFAULT_STYLES }
  end,
  check = function(file, _, state)
    if not file.text:find("buttonStyle", 1, true) or not file.text:find("Button", 1, true) then
      return
    end
    if not file.text:find("import SwiftUI", 1, true) then
      return
    end

    local styles = (state and state.styles) or DEFAULT_STYLES
    local all_exprs = file:exprs()
    local children_map = nil
    local covered_helpers = nil
    local function get_covered_helpers()
      if covered_helpers == nil then
        covered_helpers = build_covered_helpers(file)
      end
      return covered_helpers
    end
    local reported = {}

    for _, expr in ipairs(all_exprs) do
      if expr.kind == "call" and expr.callee and expr.callee.kind == "member" and unquote(expr.callee.member) == "buttonStyle" then
        local first = expr.args and expr.args[1]
        if first and is_plain_style_expr(first.expr, styles) then
          local base, chain = full_modifier_chain(all_exprs, expr)
          if is_button_call(base) and not reported[base.start] then
            reported[base.start] = true
            local covered = chain_has_hit_area(file, chain)
            if not covered then
              local label_expr = button_label_expr(base)
              if label_expr ~= nil then
                if children_map == nil then
                  children_map = build_children_map(all_exprs)
                end
                covered = label_closure_covered(file, all_exprs, children_map, label_expr, get_covered_helpers)
              end
            end
            if not covered then
              file:report {
                start = base.callee.start,
                finish = base.callee.finish,
                message = "Give this plain button's label `.contentShape(Rectangle())` (or its intended shape) so taps register across the whole target instead of only drawn pixels.",
              }
            end
          end
        end
      end
    end
  end,
  examples = {
    valid = {
      [[import SwiftUI

struct Row: View {
  var body: some View {
    Button {
      open()
    } label: {
      Text("Open")
        .padding(8)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
  }
}
]],
      [[import SwiftUI

struct Row: View {
  var body: some View {
    Button {
      open()
    } label: {
      Text("Open")
    }
    .buttonStyle(.plain)
    .contentShape(Rectangle())
  }
}
]],
      [[import SwiftUI

struct Row: View {
  var body: some View {
    Button {
      open()
    } label: {
      rowLabel
    }
    .buttonStyle(.plain)
  }

  private var rowLabel: some View {
    Text("Open")
      .padding(8)
      .contentShape(Rectangle())
  }
}
]],
      [[import SwiftUI

struct Row: View {
  var body: some View {
    Button {
      open()
    } label: {
      makeLabel("Open")
    }
    .buttonStyle(.plain)
  }

  private func makeLabel(_ title: String) -> some View {
    Text(title)
      .contentShape(Rectangle())
  }
}
]],
      [[import SwiftUI

struct RowBadge: View {
  var body: some View {
    Text("Open")
      .contentShape(Rectangle())
  }
}

struct Row: View {
  var body: some View {
    Button {
      open()
    } label: {
      RowBadge()
    }
    .buttonStyle(.plain)
  }
}
]],
      [[import SwiftUI

struct Row: View {
  var body: some View {
    Button {
      open()
    } label: {
      Text("Open")
    }
    .buttonStyle(.borderedProminent)
  }
}
]],
    },
    invalid = {
      [[import SwiftUI

struct Row: View {
  var body: some View {
    Button {
    ^^^^^^ Give this plain button's label `.contentShape(Rectangle())` (or its intended shape) so taps register across the whole target instead of only drawn pixels.
      open()
    } label: {
      Text("Open")
    }
    .buttonStyle(.plain)
  }
}
]],
      [[import SwiftUI

struct Row: View {
  var body: some View {
    Button {
    ^^^^^^ Give this plain button's label `.contentShape(Rectangle())` (or its intended shape) so taps register across the whole target instead of only drawn pixels.
      open()
    } label: {
      HStack {
        Circle()
        Text("Open")
          .contentShape(Rectangle())
      }
    }
    .buttonStyle(.plain)
  }
}
]],
      [[import SwiftUI

struct Row: View {
  var body: some View {
    Button {
    ^^^^^^ Give this plain button's label `.contentShape(Rectangle())` (or its intended shape) so taps register across the whole target instead of only drawn pixels.
      open()
    } label: {
      plainLabel
    }
    .buttonStyle(.plain)
  }

  private var plainLabel: some View {
    Text("Open")
  }
}
]],
      [[import SwiftUI

struct Row: View {
  var body: some View {
    Button {
    ^^^^^^ Give this plain button's label `.contentShape(Rectangle())` (or its intended shape) so taps register across the whole target instead of only drawn pixels.
      open()
    } label: {
      Text("Open")
        .background(Color.clear)
    }
    .buttonStyle(.borderless)
  }
}
]],
    },
  },
}
