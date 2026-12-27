extends RefCounted
## Simboli vettoriali su una sola texture. Il segno è parte della sagoma.
const PLUS := Color("61f5c2")
const MINUS := Color("ff887f")
const GLIFI := {
	"wing":"M6 38Q14 24 10 16L45 6L34 19L22 22L37 22L27 30L19 30L26 33L17 39Z",
	"blood":"M24 4C24 14 9 21 9 31A15 15 0 0 0 39 31C39 23 29 16 24 4Z M16 27Q11 36 22 39Q16 33 16 27Z",
	"blade":"M6 40L14 29L8 22L12 20L17 23L37 4L45 3L43 13L23 29L27 37L24 40L17 33L10 44Z",
	"break":"M23 4L6 10L8 29L18 39L22 29L14 29L23 14L18 15Z M32 7L42 11L39 29L24 44L30 24L24 24Z",
	"scythe":"M4 23Q12 -2 44 12L37 16Q17 10 4 23Z M32 7L36 5L39 7L19 44L12 44Z",
	"down":"M17 6H31V23H42L24 43L5 23H17Z",
	"cycle":"M7 25Q6 1 32 9L37 4L40 21L23 19L28 14Q16 11 7 25Z M41 23Q42 47 16 39L11 44L8 27L25 29L20 34Q32 37 41 23Z",
	"web":"M24 3L44 14V34L24 45L4 34V14Z M24 10L10 18V30L24 38L38 30V18Z M24 14L34 24L24 34L14 24Z",
	"shield":"M24 3L43 10L40 29Q35 40 24 45Q7 36 7 23L5 10Z M24 10L13 14Q13 30 24 37Z",
	"fire":"M22 3Q40 15 34 25L40 18Q47 38 29 43Q33 34 23 26Q25 37 18 42Q3 36 10 17L15 25Q13 17 22 3Z",
	"ice":"M21 4H27V19L39 11L42 17L30 24L42 31L39 37L27 29V44H21V29L9 37L6 31L18 24L6 17L9 11L21 19Z",
	"bolt":"M26 4H40L27 19H39L12 45L19 27H8Z",
	"rage":"M6 5L19 15H29L42 5L39 27L24 44L9 27Z M12 20L21 24V29L14 26Z M36 20L27 24V29L34 26Z",
	"snare":"M6 6L24 16L42 6V15L24 25L6 15Z M6 23L24 33L42 23V32L24 42L6 32Z",
	"stars":"M20 5L24 19L36 24L24 28L20 43L15 28L3 24L15 19Z M37 3L40 9L46 11L40 14L37 20L34 14L28 11L34 9Z",
	"skull":"M15 42V35Q6 32 6 20Q7 5 24 5Q41 5 42 21Q42 32 33 35V42Z M12 18V27L20 28V22Z M36 18V27L28 28V22Z",
	"eye":"M2 24Q23 -5 46 24Q23 53 2 24Z M14 24A10 10 0 1 0 34 24A10 10 0 1 0 14 24Z M20 24L24 17L28 24L24 31Z",
	"crown":"M4 11L16 21L24 5L32 21L44 11L38 33H10Z M11 36H37V41H11Z"
}
static var cache := {}
static func prepara() -> void:
	if not cache.is_empty():
		return
	var w := GLIFI.size()*96
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="192" viewBox="0 0 %d 128">' % [w, GLIFI.size()*64]
	for j in 2:
		var col := (PLUS if j == 0 else MINUS).to_html(false)
		var i := 0
		for k in GLIFI:
			svg += '<g transform="translate(%d,%d)"><path fill="#100e20" stroke="#%s" stroke-width="3" d="M12 3H46L55 12V46L46 55H12L3 46V12Z"/>' % [i*64,j*64,col]
			svg += '<path transform="translate(5,5)" fill="#fff6e3" fill-rule="evenodd" d="%s"/>' % GLIFI[k]
			svg += '<circle cx="50" cy="50" r="13" fill="#%s" stroke="#100e20" stroke-width="2"/><path stroke="#100e20" stroke-width="5" d="M42 50H58%s"/></g>' % [col,"M50 42V58" if j==0 else ""]
			i += 1
	var im := Image.new()
	if im.load_svg_from_string(svg+"</svg>") != OK:
		push_error("Atlante stati non valido")
		return
	im.generate_mipmaps()
	var tex := ImageTexture.create_from_image(im)
	for j in 2:
		var i := 0
		for k in GLIFI:
			var reg := AtlasTexture.new()
			reg.atlas = tex
			reg.region = Rect2(i*96,j*96,96,96)
			reg.filter_clip = true
			cache[k + ("+" if j==0 else "-")] = reg
			i += 1

static func get_icon(k: String, bene: bool) -> Texture2D:
	prepara()
	return cache.get(k + ("+" if bene else "-"))
