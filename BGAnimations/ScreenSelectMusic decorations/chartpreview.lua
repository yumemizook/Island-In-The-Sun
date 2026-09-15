-- Chart preview toggle controller for ScreenSelectMusic
-- Space key ↁEtoggleNoteField()
-- Loaded from overlay.lua so it renders above all decorations

local song = nil
local noteField = false
local previewVisible = false
local heyiwasusingthat = false
local mcbootlarder = nil
local changingSongs = false
local restartedMusic = false
local tryingToStart = false
local hackysack = false
local songChanged = false
local songChanged2 = false
local boolthatgetssettotrueonsongchangebutonlyifonatabthatisntthisone = false
local onlyChangedSteps = false
local shouldPlayMusic = false
local lockbools = false
local mintyFreshIntervalFunction = nil

local pOptions = GAMESTATE:GetPlayerState():GetCurrentPlayerOptions()

local function playMusicForPreview()
	SOUND:StopMusic()
	SCREENMAN:GetTopScreen():PlayCurrentSongSampleMusic(true, true)
	MESSAGEMAN:Broadcast("PreviewMusicStarted")
	restartedMusic = true
	songChanged = false
	boolthatgetssettotrueonsongchangebutonlyifonatabthatisntthisone = false
	hackysack = false
end

local function setPreviewPartsState(state)
	if state == nil then return end
	mcbootlarder:visible(state)
	mcbootlarder:GetChild("NoteField"):visible(state)
	heyiwasusingthat = not state
	previewVisible = state
end

local function toggleNoteField()
	local nf = mcbootlarder:GetChild("NoteField")
	if song and not noteField then -- first time setup
		noteField = true
		MESSAGEMAN:Broadcast("ChartPreviewOn")
		mcbootlarder:playcommand("SetupNoteField")
		mcbootlarder:xy(SCREEN_CENTER_X, SCREEN_CENTER_Y)
		mcbootlarder:diffusealpha(1)

		-- NoteField y is set in its own BeginCommand; nothing to do here

		if not songChanged then
			playMusicForPreview()
			tryingToStart = true
		else
			tryingToStart = false
		end
		songChanged = false
		hackysack = false
		previewVisible = true
		return true
	end

	if song then
		nf:diffusealpha(1)
		if mcbootlarder:IsVisible() then
			mcbootlarder:visible(false)
			nf:visible(false)
			MESSAGEMAN:Broadcast("ChartPreviewOff")
			previewVisible = false
			hackysack = changingSongs
			changingSongs = false
			return false
		else
			mcbootlarder:visible(true)
			nf:visible(true)
			if boolthatgetssettotrueonsongchangebutonlyifonatabthatisntthisone or songChanged or songChanged2 then
				if not restartedMusic then
					playMusicForPreview()
				end
				boolthatgetssettotrueonsongchangebutonlyifonatabthatisntthisone = false
				hackysack = false
				songChanged = false
				songChanged2 = false
			end
			MESSAGEMAN:Broadcast("ChartPreviewOn")
			previewVisible = true
			return true
		end
	end
	return false
end

-- Input callback: Space ↁEtoggle chart preview
local function chartPreviewInput(event)
	if event.type ~= "InputEventType_Release" then
		if event.DeviceInput.button == "DeviceButton_space" then
			toggleNoteField()
		end
	end
	return false
end

local t = Def.ActorFrame {
	Name = "ChartPreviewController",

	InitCommand = function(self)
		-- Set high draworder so we always sort above other overlay elements
		self:draworder(9000)
	end,

	BeginCommand = function(self)
		mcbootlarder = self:GetChild("ChartPreview")
		SCREENMAN:GetTopScreen():AddInputCallback(chartPreviewInput)
		self:GetParent():SortByDrawOrder()
	end,

	CurrentSongChangedMessageCommand = function(self)
		local bong = GAMESTATE:GetCurrentSong()

		if not bong and noteField and mcbootlarder:IsVisible() then
			setPreviewPartsState(false)
			MESSAGEMAN:Broadcast("ChartPreviewOff")
		end

		if noteField and bong ~= song then
			songChanged2 = true
			restartedMusic = false
		else
			songChanged2 = false
		end

		if noteField and not previewVisible then
			songChanged = true
		end

		if noteField and heyiwasusingthat then
			boolthatgetssettotrueonsongchangebutonlyifonatabthatisntthisone = true
		end

		changingSongs = true
		tryingToStart = false

		if noteField and songChanged2 and previewVisible then
			mcbootlarder:GetChild("NoteField"):finishtweening()
			mcbootlarder:GetChild("NoteField"):diffusealpha(0)
		end

		song = bong
	end,

	DelayedChartUpdateMessageCommand = function(self)
		local s = GAMESTATE:GetCurrentSong()
		local st = GAMESTATE:GetCurrentSteps()
		local unexpectedlyChangedSong = s ~= song

		shouldPlayMusic = false
		shouldPlayMusic = shouldPlayMusic or (noteField and mcbootlarder:GetChild("NoteField") and mcbootlarder:GetChild("NoteField"):IsVisible())
		shouldPlayMusic = shouldPlayMusic or boolthatgetssettotrueonsongchangebutonlyifonatabthatisntthisone
		shouldPlayMusic = shouldPlayMusic or hackysack
		shouldPlayMusic = shouldPlayMusic and (not onlyChangedSteps or unexpectedlyChangedSong) and not tryingToStart

		if onlyChangedSteps and not shouldPlayMusic then
			if st ~= nil then
				if st:GetPreviewMusicPath() ~= self.stepspreview then
					shouldPlayMusic = true
					self:queuecommand("PlayingSampleMusic")
				end
			end
		end

		if st ~= nil then
			self.stepspreview = st:GetPreviewMusicPath()
		else
			self.stepspreview = nil
		end

		boolthatgetssettotrueonsongchangebutonlyifonatabthatisntthisone = false
		hackysack = false
		tryingToStart = false
		songChanged = false
		onlyChangedSteps = true
	end,

	PlayingSampleMusicMessageCommand = function(self)
		if shouldPlayMusic then
			shouldPlayMusic = false
			local s = GAMESTATE:GetCurrentSong()
			if s then
				if mcbootlarder and mcbootlarder:GetChild("NoteField") then
					mcbootlarder:GetChild("NoteField"):diffusealpha(1)
				end
				playMusicForPreview()
			end
		end
	end,

	CurrentStepsChangedMessageCommand = function(self)
		local topscr = SCREENMAN:GetTopScreen()
		if mintyFreshIntervalFunction ~= nil then
			topscr:clearInterval(mintyFreshIntervalFunction)
			mintyFreshIntervalFunction = nil
		end
		mintyFreshIntervalFunction = topscr:setInterval(function()
			if mintyFreshIntervalFunction ~= nil then
				topscr:clearInterval(mintyFreshIntervalFunction)
				mintyFreshIntervalFunction = nil
			end
		end, 0.05)
		if not lockbools and not songChanged2 then
			onlyChangedSteps = true
		end
		lockbools = false
	end,

	OptionsScreenClosedMessageCommand = function(self)
		-- NoteField y is set in BeginCommand; re-apply after options close
		local nf = mcbootlarder and mcbootlarder:GetChild("NoteField")
		if not nf then return end
		nf:y(SCREEN_HEIGHT / 2 - 120)
	end,
}

t[#t + 1] = LoadActorWithParams("../_chartpreview.lua", {})

return t
