-- Dracula (https://draculatheme.com/contribute#color-palette), same palette as
-- kitty, tmux, nvim, bat, btop, starship, yazi and the Hammerspoon cheat sheet.
return {
  black = 0xff21222c,
  white = 0xfff8f8f2,
  red = 0xffff5555,
  green = 0xff50fa7b,
  blue = 0xff8be9fd,      -- Dracula cyan
  yellow = 0xfff1fa8c,
  orange = 0xffffb86c,
  magenta = 0xffbd93f9,   -- Dracula purple
  pink = 0xffff79c6,
  grey = 0xff6272a4,      -- Dracula comment
  transparent = 0x00000000,

  -- The bar itself is invisible: every group floats in its own "island".
  bar = {
    bg = 0x00000000,
    border = 0x00000000,
  },
  island = 0xeb282a36,         -- Dracula background, 92% opaque
  island_border = 0x55bd93f9,  -- faint purple outline
  popup = {
    bg = 0xf0282a36,
    border = 0xffbd93f9,
  },
  bg1 = 0xeb282a36,
  bg2 = 0xff44475a,       -- Dracula current line

  with_alpha = function(color, alpha)
    if alpha > 1.0 or alpha < 0.0 then return color end
    return (color & 0x00ffffff) | (math.floor(alpha * 255.0) << 24)
  end,
}
