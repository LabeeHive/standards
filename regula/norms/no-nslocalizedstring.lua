regula.norm {
  id = "no-nslocalizedstring",
  description = "Write user-facing text with `String(localized:defaultValue:)` instead of `NSLocalizedString`",
  severity = "warning",
  group = "style",
  check = function(file)
    if not file.text:find("NSLocalizedString", 1, true) then return end
    for _, range in ipairs(file:dotted_uses("NSLocalizedString", true)) do
      file:report {
        start = range.start,
        finish = range.finish,
        message = "Use `String(localized:defaultValue:)` instead of `NSLocalizedString`.",
      }
    end
  end,
  examples = {
    valid = {
      "let title = String(localized: \"settings.title\", defaultValue: \"Settings\")\n",
      "let note = \"NSLocalizedString(\\\"x\\\", comment: \\\"\\\")\"\n",
    },
    invalid = {
      [[let title = NSLocalizedString("settings.title", comment: "")
            ^^^^^^^^^^^^^^^^^ Use `String(localized:defaultValue:)` instead of `NSLocalizedString`.
]],
    },
  },
}
