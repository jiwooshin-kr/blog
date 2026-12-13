-- In PDF output, write a callout the way a mathematics textbook writes a
-- proof, instead of as a colored box.
--
--   title starts with "Proof"  ->  amsthm proof: "Proof." ... end-of-proof square
--   any other title            ->  "Title." in bold, run in, then the text
--
-- HTML output is left alone: there the callouts are the collapsible notes.

local function latex(s)
  return pandoc.RawInline("latex", s)
end

-- Quarto hands over title and content as inlines, as one block, or as a
-- list of blocks, depending on the callout. Bring both to one shape.
local function inlines_of(x)
  if x == nil then
    return pandoc.Inlines({})
  end
  local t = pandoc.utils.type(x)
  if t == "Inlines" then
    return x
  elseif t == "Block" then
    return pandoc.Inlines(x.content or {})
  elseif t == "Blocks" then
    return pandoc.utils.blocks_to_inlines(x)
  end
  return pandoc.Inlines({ pandoc.Str(pandoc.utils.stringify(x)) })
end

local function blocks_of(x)
  local t = pandoc.utils.type(x)
  if t == "Blocks" then
    return x
  elseif t == "Block" then
    if x.t == "Div" then
      return x.content
    end
    return pandoc.Blocks({ x })
  end
  return pandoc.Blocks(x or {})
end

function Callout(node)
  if not quarto.doc.is_format("latex") then
    return nil
  end

  local title_inlines = inlines_of(node.title)
  local title = pandoc.utils.stringify(title_inlines)
  local content = blocks_of(node.content)
  local out = pandoc.Blocks({})

  if title:match("^Proof") then
    local head = pandoc.Inlines({ latex("\\begin{proof}[") })
    head:extend(title_inlines)
    -- the proof environment sets the paragraph skip to zero; restore it
    head:insert(latex("]\\setlength{\\parskip}{6pt plus 2pt minus 1pt}"))
    out:insert(pandoc.Plain(head))
    out:extend(content)
    out:insert(pandoc.RawBlock("latex", "\\end{proof}"))
    return out
  end

  -- a derivation or a side note: bold run-in title, no end mark
  local head = pandoc.Inlines({ latex("\\medskip\\noindent\\textbf{") })
  head:extend(title_inlines)
  if not title:match("[%.%?%!]$") then
    head:insert(pandoc.Str("."))
  end
  head:insert(latex("}\\enspace "))

  local first = content[1]
  if first and (first.t == "Para" or first.t == "Plain") then
    head:extend(first.content)
    content[1] = pandoc.Para(head)
  else
    content:insert(1, pandoc.Para(head))
  end
  out:extend(content)
  out:insert(pandoc.RawBlock("latex", "\\medskip"))
  return out
end
