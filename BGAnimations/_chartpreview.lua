-- Chart preview actor — IITS build (no CDG, no seek bar)
-- NoteField target anchored to screen bottom (downscroll friendly)
local prevZoom = 1.0

local translated_info = {
	Paused = THEME:GetString("ChartPreview", "Paused"),
}

local t = Def.ActorFrame {
	Name = "ChartPreview",
	InitCommand = function(self)
		self:visible(false)
	end,
	CurrentSongChangedMessageCommand = function(self)
		self:GetChild("pausetext"):settext("")
	end,
	SetupNoteFieldCommand = function(self)
		self:playcommand("NoteFieldVisible")
	end,
	ChartPreviewOnMessageCommand = function(self)
		self:GetChild("NoteField"):playcommand("LoadNoteData", {steps = GAMESTATE:GetCurrentSteps()})
	end,
	NoteFieldVisibleMessageCommand = function(self)
		self:visible(true)
	end,
	OptionsScreenClosedMessageCommand = function(self)
		local nf = self:GetChild("NoteField")
		if not nf then return end
		-- target at screen bottom; NoteFieldPreview applies reverse internally
		nf:y(SCREEN_HEIGHT / 2 - 200)
	end,

	Def.NoteFieldPreview {
		Name = "NoteField",
		DrawDistanceBeforeTargetsPixels = 700,
		DrawDistanceAfterTargetsPixels = 0,

		BeginCommand = function(self)
			self:zoom(prevZoom)
			self:x(0)
			-- target near screen bottom (frame is at SCREEN_CENTER_Y)
			self:y(SCREEN_HEIGHT / 2 - 200)
			self:draworder(200)
			self:GetParent():SortByDrawOrder()
		end,
		CurrentStepsChangedMessageCommand = function(self, params)
			local steps = params.ptr
			if self:GetParent():GetVisible() then
				self:playcommand("LoadNoteData", {steps = steps})
			end
		end,
		LoadNoteDataCommand = function(self, params)
			local steps = params.steps
			if steps ~= nil then
				self:LoadNoteData(steps)
			else
				self:LoadDummyNoteData()
			end
		end,
	},

	-- Full-screen dark overlay behind the notefield
	Def.Quad {
		Name = "BG",
		InitCommand = function(self)
			self:xy(0, 0):zoomto(SCREEN_WIDTH, SCREEN_HEIGHT)
			self:diffuse(color("0.03,0.03,0.03,0.92")):draworder(100)
		end,
	},

	-- Pause indicator at screen center
	LoadFont("Common Large") .. {
		Name = "pausetext",
		InitCommand = function(self)
			self:xy(0, 0):draworder(300):zoom(0.7)
			self:settext(""):diffuse(color("0.8,0,0"))
			self:shadowlength(1):shadowcolor(0, 0, 0, 1)
		end,
		NoteFieldVisibleMessageCommand = function(self)
			self:settext("")
		end,
		PreviewMusicStartedMessageCommand = function(self)
			self:playcommand("Set")
		end,
		SetCommand = function(self)
			if SCREENMAN:GetTopScreen():IsSampleMusicPaused() then
				self:settext(translated_info["Paused"])
			else
				self:settext("")
			end
		end,
		MusicPauseToggledMessageCommand = function(self)
			self:playcommand("Set")
		end,
	},
}

return t
