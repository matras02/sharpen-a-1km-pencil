-- Short non-musical effects from the Studio installation. No uploaded audio.
local SoundService=game:GetService("SoundService")
return function()
	local function sound(name,file)
		local s=Instance.new("Sound")
		s.Name=name
		s.SoundId="rbxasset://sounds/"..file
		s.Parent=SoundService
		return s
	end
	local scrape=sound("Blade","action_get_up.mp3")
	local tick=sound("Trade","volume_slider.ogg")
	local rng=Random.new()
	return function(code)
		local s
		if code=="cut" or code=="collected" then
			s=scrape
			s.Volume=if code=="cut" then .28 else .2
			s.PlaybackSpeed=if code=="cut" then rng:NextNumber(1.24,1.52) else 1.94
		elseif code=="gold" or code=="sold" or code=="bought" then
			s=tick s.Volume=.18
			s.PlaybackSpeed=if code=="sold" then 1.3 elseif code=="bought" then 1.65 else 1.87
		else return end
		s.TimePosition=0
		s:Play()
	end
end
