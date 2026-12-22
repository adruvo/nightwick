class_name Palette
extends RefCounted
## Colors used by code (theme builder, custom drawing). The interface is iron and brass from a
## smithy at night, the dark outside is violet. After a change run
## tools/build_theme.cmd to regenerate the theme.

const BACKGROUND_DEEP: Color = Color("06050b")
const BACKGROUND: Color = Color("0d0a0f")
const SURFACE: Color = Color("18131a")
const SURFACE_RAISED: Color = Color("2b2228")
const SURFACE_HOVER: Color = Color("46342f")
const OUTLINE: Color = Color("5a4840")
const OUTLINE_BRIGHT: Color = Color("a07e5c")
const TEXT: Color = Color("f7eddb")
const TEXT_DIM: Color = Color("bdb0a6")
const ACCENT: Color = Color("ffc247")
const ACCENT_BRIGHT: Color = Color("ffe08c")
const ACCENT_TEXT: Color = Color("1c1004")
## The hot end of the flame and the embers.
const EMBER: Color = Color("ff7a2f")
## Nightmare eyes and everything that belongs to the dark.
const NIGHT: Color = Color("8f9bff")
const IRON: Color = Color("2b2238")
const IRON_LIGHT: Color = Color("5d4b69")

## Set by Settings. When on, meaning is never carried by red against green.
static var color_safe: bool = false


static func positive() -> Color:
	return Color("4cc9f0") if color_safe else Color("7fdc8f")


static func negative() -> Color:
	return Color("f77f00") if color_safe else Color("ff6464")
