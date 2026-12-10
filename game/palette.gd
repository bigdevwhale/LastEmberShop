extends RefCounted

# Light paper is the base palette; the night theme is derived from it so every
# screen keeps one list of colours. Paper turns to blue-grey night paper, sepia
# ink turns to cream, and accents are lifted so they read on the dark sheet.
static var dark := false

static func tc(c:Color) -> Color:
	if not dark: return c
	var l:=c.get_luminance()
	if l>=0.62:
		var hue:=c.h if c.s>0.22 else 0.57
		return Color.from_hsv(hue,clampf(c.s*0.6,0.18,0.4),0.11+(1.0-l)*0.55,c.a)
	if l<=0.3:
		return Color.from_hsv(0.1,0.17,clampf(0.96-l*0.45,0.8,0.96),c.a)
	return Color.from_hsv(c.h,c.s*0.9,minf(1.0,c.v*1.3+0.08),c.a)
