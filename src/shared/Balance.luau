-- Three blanks made for this bench. Lengths are in studs, travel in crank revolutions.
local B = {
	limit = 1.33, axis = 5.4, tip = -3.2, stock = 1.8, blunt = 1.31, point = .026, slope = .235,
	pencils = {
		{grade="HB", name="Мёд", sides=6, core=.52, wood=4.5, lead=2.25,
			body=0xFFB315, edge=0xDD6B10, stripe=0xFFCF38, foil="572D22", cap=0x2B4545, rubber=0xE57260},
		{grade="2B", name="Лагуна", sides=8, core=.62, wood=4, lead=2.75,
			body=0x147679, edge=0x103953, stripe=0x67D7BC, foil="FFE5A1", cap=0xF5C25D, rubber=0xFAE5C2},
		{grade="4B", name="Вишня", sides=6, core=.75, wood=3.5, lead=3.5,
			body=0xBD2838, edge=0x72233C, stripe=0xFFE1AA, foil="FFE5AC", cap=0x242637, rubber=0xD64542},
	}
}
function B.radius(spec,turn)
	local wood=math.clamp(turn/spec.wood,0,1)
	local lead=math.clamp((turn-spec.wood)/spec.lead,0,1)
	return B.blunt+(spec.core-B.blunt)*wood+(B.point-spec.core)*lead
end
return B
