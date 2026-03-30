local curStage = GAMESTATE:GetCurrentStage();
local curStageIndex = (GAMESTATE.GetCurrentStageIndex and GAMESTATE:GetCurrentStageIndex()) or 0;
local t = LoadFallbackB();

local function GetSteps( pnPlayer )
	local steps = GAMESTATE:GetCurrentSteps( pnPlayer )
	local song = GAMESTATE:GetCurrentSong()

	-- Validation: Ensure steps belong to the current song to avoid stale data during transitions
	-- Defensive check: ensure steps is userdata and has GetSong method
	if steps and song and type(steps) == "userdata" and steps.GetSong and steps:GetSong() ~= song then
		steps = nil
	end

	if not steps then
		-- Fallback to the other player if the current one isn't joined or is stale
		if pnPlayer == PLAYER_1 then
			steps = GAMESTATE:GetCurrentSteps( PLAYER_2 )
		else
			steps = GAMESTATE:GetCurrentSteps( PLAYER_1 )
		end
		if steps and song and type(steps) == "userdata" and steps.GetSong and steps:GetSong() ~= song then
			steps = nil
		end
	end

	-- Final Fallback: If still nil, try to get the first available chart for the song
	if not steps and song then
		local st = GAMESTATE:GetCurrentStyle():GetStepsType()
		local allSteps = song:GetStepsByStepsType(st)
		if allSteps and #allSteps > 0 then
			steps = allSteps[1]
		end
	end

	return steps
end

local function PercentScore(pn)
	local t = LoadFont("_overpass Score")..{
		InitCommand=function(self) self:zoom(1):diffuse(Color("Black")):diffusealpha(0.75) end;
		BeginCommand=function(self) self:playcommand("Set") end;
		SetCommand=function(self)
			if pn == PLAYER_2 then
				-- Overall MSD Decimal Part for P2
				local song = GAMESTATE:GetCurrentSong()
				local steps = GetSteps(PLAYER_1)
				if song and steps then
					local rate = GAMESTATE:GetSongOptionsObject("ModsLevel_Song"):MusicRate()
					local msd = steps:GetMSD(rate, 1)
					local _, decimal = math.modf(msd)
					self:settextf(".%02d", math.floor(decimal * 100))
				else
					self:settext(".00")
				end
			else
				-- Standard High Score for P1
				local SongOrCourse = GAMESTATE:GetCurrentSong();
				local StepsOrTrail = GAMESTATE:GetCurrentSteps(pn);

				local profile, scorelist;
				local text = "";
				if SongOrCourse and StepsOrTrail then
					profile = PROFILEMAN:GetProfile(pn) or PROFILEMAN:GetMachineProfile();
					local success, scorelist = pcall(function() 
						return profile:GetHighScoreList(SongOrCourse, StepsOrTrail) 
					end)
					
					local topscore = nil
					if success and scorelist then
						local scores = scorelist:GetHighScores()
						topscore = scores[1]
					end
					
					if topscore then
						text = string.format("%.2f%%", topscore:GetPercentDP()*100.0);
						if text == "100.00%" then text = "100%" end
					else
						text = "0.00%"
					end
				else
					text = ""
				end
				self:settext(text);
			end
		end;
		CurrentSongChangedMessageCommand=function(self) self:finishtweening():queuecommand("Set") end;
		CurrentStepsP1ChangedMessageCommand=function(self) self:finishtweening():queuecommand("Set") end;
		CurrentStepsP2ChangedMessageCommand=function(self) self:finishtweening():queuecommand("Set") end;
		CurrentRateChangedMessageCommand=function(self) self:finishtweening():queuecommand("Set") end;
	};

	return t;
end

local function OverallMSDGrade(pn)
	if pn == PLAYER_1 then return Def.Actor {} end

	return LoadFont("_overpass Score")..{
		InitCommand=function(self) 
			self:zoom(1.5):diffuse(Color("Black")):diffusealpha(0.75):horizalign(right)
			self:x(24):y(0) -- Relative to parent alignment in decorations
		end;
		BeginCommand=function(self) self:playcommand("Set") end;
		SetCommand=function(self)
			local song = GAMESTATE:GetCurrentSong()
			local steps = GetSteps(PLAYER_1)
			if song and steps then
				local rate = GAMESTATE:GetSongOptionsObject("ModsLevel_Song"):MusicRate()
				local msd = steps:GetMSD(rate, 1)
				self:settext(tostring(math.floor(msd)))
			else
				self:settext("0")
			end
		end;
		CurrentSongChangedMessageCommand=function(self) self:finishtweening():queuecommand("Set") end;
		CurrentStepsP1ChangedMessageCommand=function(self) self:finishtweening():queuecommand("Set") end;
		CurrentStepsP2ChangedMessageCommand=function(self) self:finishtweening():queuecommand("Set") end;
		CurrentRateChangedMessageCommand=function(self) self:finishtweening():queuecommand("Set") end;
	};
end

-- Banner underlay
-- t[#t+1] = Def.ActorFrame {
    -- InitCommand=function(self) self:x(SCREEN_CENTER_X-230):draworder(125) end;
    -- OffCommand=function(self) self:smooth(0.2):diffusealpha(0) end;
    -- Def.Quad {
        -- InitCommand=function(self) self:zoomto(468,196):diffuse(color("#fce1a1")):diffusealpha(0.4):vertalign(top):y(SCREEN_CENTER_Y-230) end;
      -- };
-- };

-- Banner 

t[#t+1] = LoadActor(THEME:GetPathG("ScreenSelectMusic", "banner overlay")) .. {
		InitCommand=function(self) self:zoom(1):x(SCREEN_CENTER_X-228):y(SCREEN_CENTER_Y-165-20):draworder(47) end;
		OnCommand=function(self)
			self:diffuse(StageToColor(curStage));
			self:zoomy(0):decelerate(0.3):zoomy(1);
		end;
		OffCommand=function(self) self:decelerate(0.15):zoomx(0) end;
	};


-- Genre/Artist data
t[#t+1] = LoadActor(THEME:GetPathG("ScreenSelectMusic", "info pane")) .. {
		InitCommand=function(self) self:horizalign(center):x(SCREEN_CENTER_X-228):y(SCREEN_CENTER_Y-75-6):zoom(1) end;
		OnCommand=function(self)
			self:diffuse(ColorMidTone(StageToColor(curStage)));
			self:zoomx(0):diffusealpha(0):decelerate(0.3):zoomx(1):diffusealpha(1);
		end;
		OffCommand=function(self)
			self:sleep(0.3):decelerate(0.15):zoomx(0):diffusealpha(0);
		end;
		};

t[#t+1] = Def.ActorFrame {
    InitCommand=function(self) self:x(SCREEN_CENTER_X-330+6-138):draworder(126) end;
    OnCommand=function(self) self:diffusealpha(0):smooth(0.3):diffusealpha(1) end;
    OffCommand=function(self) self:smooth(0.3):diffusealpha(0) end;
    -- Length
	StandardDecorationFromFileOptional("SongTime","SongTime") .. {
	SetCommand=function(self)
		local curSelection = GAMESTATE:GetCurrentSong();
		local length = (curSelection and curSelection:MusicLengthSeconds()) or 0.0;
		if curSelection then
			if curSelection:IsLong() then self:queuecommand("Long")
			elseif curSelection:IsMarathon() then self:queuecommand("Marathon")
			else self:queuecommand("Reset") end
		else
			self:queuecommand("Reset")
		end
		self:settext( SecondsToMSS(length) );
	end;
    	CurrentSongChangedMessageCommand=function(self) self:queuecommand("Set") end;
    	CurrentCourseChangedMessageCommand=function(self) self:queuecommand("Set") end;
    	CurrentTrailP1ChangedMessageCommand=function(self) self:queuecommand("Set") end;
    	CurrentTrailP2ChangedMessageCommand=function(self) self:queuecommand("Set") end;
    };
};

-- Course count and type
t[#t+1] = Def.ActorFrame {
    InitCommand=function(self) self:x(SCREEN_CENTER_X-200):draworder(126) end;
    OnCommand=function(self) self:diffusealpha(0):smooth(0.3):diffusealpha(1) end;
    OffCommand=function(self) self:smooth(0.2):diffusealpha(0) end;
	LoadFont("Common Condensed") .. { 
          InitCommand=function(self) self:horizalign(right):zoom(1.0):y(SCREEN_CENTER_Y-78+2-6):maxwidth(180):diffuse(color("#DFE2E9")):visible(GAMESTATE:IsCourseMode()) end;
          CurrentCourseChangedMessageCommand=function(self) self:queuecommand("Set") end; 
          ChangedLanguageDisplayMessageCommand=function(self) self:queuecommand("Set") end; 
          SetCommand=function(self) 
               local course = GAMESTATE:GetCurrentCourse(); 
               if course then
                    self:settext(course:GetEstimatedNumStages() .. " songs"); 
                    self:queuecommand("Refresh");
				else
					self:settext("");
					self:queuecommand("Refresh"); 	
               end 
          end; 
		};
};
t[#t+1] = Def.ActorFrame {
    InitCommand=function(self) self:x(SCREEN_CENTER_X+5):draworder(126) end;
    OnCommand=function(self) self:diffusealpha(0):smooth(0.3):diffusealpha(1) end;
    OffCommand=function(self) self:smooth(0.2):diffusealpha(0) end;
	LoadFont("Common Condensed") .. { 
          InitCommand=function(self) self:horizalign(right):zoom(1.0):y(SCREEN_CENTER_Y-76-6):maxwidth(180):diffuse(color("#DFE2E9")):visible(GAMESTATE:IsCourseMode()) end;
          CurrentCourseChangedMessageCommand=function(self) self:queuecommand("Set") end; 
          ChangedLanguageDisplayMessageCommand=function(self) self:queuecommand("Set") end; 
          SetCommand=function(self) 
               local course = GAMESTATE:GetCurrentCourse(); 
               if course then
                    self:settext(CourseTypeToLocalizedString(course:GetCourseType())); 
                    self:queuecommand("Refresh");
				else
					self:settext("");
					self:queuecommand("Refresh"); 	
               end 
          end; 
		};
};
-- CourseContentsList removed as it crashes in Etterna
-- t[#t+1] = StandardDecorationFromFileOptional("CourseContentsList","CourseContentsList");


if not GAMESTATE:IsCourseMode() then

-- P1 Difficulty Pane
t[#t+1] = Def.ActorFrame {
		InitCommand=function(self) self:visible(GAMESTATE:IsHumanPlayer(PLAYER_1)):horizalign(center):x(SCREEN_CENTER_X-210-32):y(SCREEN_CENTER_Y+230+10) end;
		OnCommand=function(self) self:zoomy(0.8):diffusealpha(0):smooth(0.4):diffusealpha(1):zoomy(1) end;
		PlayerJoinedMessageCommand=function(self,param)
			if param.Player == PLAYER_1 then
				(function(self) self:visible(true):diffusealpha(0):linear(0.3):diffusealpha(1) end)(self);
			end;
		end;
		OffCommand=function(self) self:decelerate(0.3):diffusealpha(0) end;
		LoadActor(THEME:GetPathG("ScreenSelectMusic", "pane background")) .. {
			CurrentStepsP1ChangedMessageCommand=function(self) self:queuecommand("Set") end; 
			PlayerJoinedMessageCommand=function(self) self:queuecommand("Set"):diffusealpha(0):decelerate(0.3):diffusealpha(1) end;
			ChangedLanguageDisplayMessageCommand=function(self) self:queuecommand("Set") end;
			SetCommand=function(self)
					stepsP1 = GAMESTATE:GetCurrentSteps(PLAYER_1)
					local song = GAMESTATE:GetCurrentSong();
					if song then 
						if stepsP1 ~= nil then
							local st = stepsP1:GetStepsType();
							local diff = stepsP1:GetDifficulty();
							local courseType = GAMESTATE:IsCourseMode() and SongOrCourse:GetCourseType() or nil;
							local cd = GetCustomDifficulty(st, diff, courseType);
							self:finishtweening():linear(0.2):diffuse(ColorLightTone(CustomDifficultyToColor(cd)));
						else
							self:diffuse(color("#666666"));
						end
					else
							self:diffuse(color("#666666"));
					end
				  end
		};
		LoadFont("StepsDisplay meter") .. { 
			  InitCommand=function(self) self:zoom(1.25):diffuse(color("#000000")):addx(-143):addy(13) end;
			  OnCommand=function(self) self:diffusealpha(0):smooth(0.2):diffusealpha(0.75) end;
			  OffCommand=function(self) self:linear(0.3):diffusealpha(0) end;
			  CurrentStepsP1ChangedMessageCommand=function(self) self:queuecommand("Set") end; 
			  PlayerJoinedMessageCommand=function(self) self:queuecommand("Set"):diffusealpha(0):linear(0.3):diffusealpha(0.75) end;
			  ChangedLanguageDisplayMessageCommand=function(self) self:queuecommand("Set") end;
			  SetCommand=function(self)
				stepsP1 = GAMESTATE:GetCurrentSteps(PLAYER_1)
				local song = GAMESTATE:GetCurrentSong();
				if song then 
					if stepsP1 ~= nil then
						local st = stepsP1:GetStepsType();
						local diff = stepsP1:GetDifficulty();
						local courseType = GAMESTATE:IsCourseMode() and SongOrCourse:GetCourseType() or nil;
						local cd = GetCustomDifficulty(st, diff, courseType);
						self:settext(stepsP1:GetMeter())
					else
						self:settext("")
					end
				else
					self:settext("")
				end
			  end
		};
		LoadFont("Common Italic Condensed") .. { 
			  InitCommand=function(self) self:uppercase(true):zoom(1):addy(-40):addx(-143):diffuse(color("#000000")):maxwidth(115) end;
			  OnCommand=function(self) self:diffusealpha(0):smooth(0.2):diffusealpha(0.75) end;
			  OffCommand=function(self) self:linear(0.3):diffusealpha(0) end;
			  CurrentStepsP1ChangedMessageCommand=function(self) self:queuecommand("Set") end; 
			  PlayerJoinedMessageCommand=function(self) self:queuecommand("Set"):diffusealpha(0):linear(0.3):diffusealpha(0.75) end;
			  ChangedLanguageDisplayMessageCommand=function(self) self:queuecommand("Set") end;
			  SetCommand=function(self)
				stepsP1 = GAMESTATE:GetCurrentSteps(PLAYER_1)
				local song = GAMESTATE:GetCurrentSong();
				if song then 
					if stepsP1 ~= nil then
						local st = stepsP1:GetStepsType();
						local diff = stepsP1:GetDifficulty();
						local courseType = GAMESTATE:IsCourseMode() and SongOrCourse:GetCourseType() or nil;
						local cd = GetCustomDifficulty(st, diff, courseType);
						self:settext(THEME:GetString("CustomDifficulty",ToEnumShortString(diff)));
					else
						self:settext("")
					end
				else
					self:settext("")
				end
			  end
		};
		LoadFont("Common Normal") .. { 
			  InitCommand=function(self) self:uppercase(true):zoom(0.75):addy(-20):addx(-143):diffuse(color("#000000")):maxwidth(130) end;
			  OnCommand=function(self) self:diffusealpha(0):smooth(0.2):diffusealpha(0.75) end;
			  OffCommand=function(self) self:linear(0.3):diffusealpha(0) end;
			  CurrentStepsP1ChangedMessageCommand=function(self) self:queuecommand("Set") end; 
			  PlayerJoinedMessageCommand=function(self) self:queuecommand("Set"):diffusealpha(0):linear(0.3):diffusealpha(0.75) end;
			  ChangedLanguageDisplayMessageCommand=function(self) self:queuecommand("Set") end;
			  SetCommand=function(self)
				stepsP1 = GAMESTATE:GetCurrentSteps(PLAYER_1)
				local song = GAMESTATE:GetCurrentSong();
				if song then 
					if stepsP1 ~= nil then
						local st = stepsP1:GetStepsType();
						local diff = stepsP1:GetDifficulty();
						local courseType = GAMESTATE:IsCourseMode() and SongOrCourse:GetCourseType() or nil;
						local cd = GetCustomDifficulty(st, diff, courseType);
						self:settext(THEME:GetString("StepsType",ToEnumShortString(st)));
					else
						self:settext("")
					end
				else
					self:settext("")
				end
			  end
		};
	};
	
-- P2 Difficulty Pane	
t[#t+1] = Def.ActorFrame {
		InitCommand=function(self) self:visible(GAMESTATE:IsHumanPlayer(PLAYER_2)):horizalign(center):x(SCREEN_CENTER_X+210+32):y(SCREEN_CENTER_Y+230+10) end;
		OnCommand=function(self) self:zoomy(0.8):diffusealpha(0):smooth(0.4):diffusealpha(1):zoomy(1) end;
		PlayerJoinedMessageCommand=function(self,param)
			if param.Player == PLAYER_2 then
				(function(self) self:visible(true):diffusealpha(0):linear(0.3):diffusealpha(1) end)(self);
			end;
		end;
		OffCommand=function(self) self:decelerate(0.3):diffusealpha(0) end;
		LoadActor(THEME:GetPathG("ScreenSelectMusic", "pane background")) .. {
			InitCommand=function(self) self:zoomx(-1) end;
			CurrentStepsP2ChangedMessageCommand=function(self) self:queuecommand("Set") end; 
			PlayerJoinedMessageCommand=function(self) self:queuecommand("Set"):diffusealpha(0):decelerate(0.3):diffusealpha(1) end;
			ChangedLanguageDisplayMessageCommand=function(self) self:queuecommand("Set") end;
			SetCommand=function(self)
					stepsP2 = GAMESTATE:GetCurrentSteps(PLAYER_2)
					local song = GAMESTATE:GetCurrentSong();
					if song then 
						if stepsP2 ~= nil then
							local st = stepsP2:GetStepsType();
							local diff = stepsP2:GetDifficulty();
							local courseType = GAMESTATE:IsCourseMode() and SongOrCourse:GetCourseType() or nil;
							local cd = GetCustomDifficulty(st, diff, courseType);
							self:finishtweening():linear(0.2):diffuse(ColorLightTone(CustomDifficultyToColor(cd)));
						else
							self:diffuse(color("#666666"));
						end
					else
						self:diffuse(color("#666666"));
					end
				  end
		};
		LoadFont("StepsDisplay meter") .. { 
			  InitCommand=function(self) self:zoom(1.25):diffuse(color("#000000")):addx(143):addy(13) end;
			  OnCommand=function(self) self:diffusealpha(0):smooth(0.2):diffusealpha(0.75) end;
			  OffCommand=function(self) self:linear(0.3):diffusealpha(0) end;
			  CurrentStepsP2ChangedMessageCommand=function(self) self:queuecommand("Set") end; 
			  PlayerJoinedMessageCommand=function(self) self:queuecommand("Set"):diffusealpha(0):linear(0.3):diffusealpha(0.75) end;
			  ChangedLanguageDisplayMessageCommand=function(self) self:queuecommand("Set") end;
			  SetCommand=function(self)
				stepsP2 = GAMESTATE:GetCurrentSteps(PLAYER_2)
				local song = GAMESTATE:GetCurrentSong();
				if song then 
					if stepsP2 ~= nil then
						local st = stepsP2:GetStepsType();
						local diff = stepsP2:GetDifficulty();
						local courseType = GAMESTATE:IsCourseMode() and SongOrCourse:GetCourseType() or nil;
						local cd = GetCustomDifficulty(st, diff, courseType);
						self:settext(stepsP2:GetMeter())
					else
						self:settext("")
					end
				else
					self:settext("")
				end
			  end
		};
		LoadFont("Common Italic Condensed") .. { 
			  InitCommand=function(self) self:uppercase(true):zoom(1):addy(-40):addx(143):diffuse(color("#000000")):maxwidth(115) end;
			  OnCommand=function(self) self:diffusealpha(0):smooth(0.2):diffusealpha(0.75) end;
			  OffCommand=function(self) self:linear(0.3):diffusealpha(0) end;
			  CurrentStepsP2ChangedMessageCommand=function(self) self:queuecommand("Set") end; 
			  PlayerJoinedMessageCommand=function(self) self:queuecommand("Set"):diffusealpha(0):linear(0.3):diffusealpha(0.75) end;
			  ChangedLanguageDisplayMessageCommand=function(self) self:queuecommand("Set") end;
			  SetCommand=function(self)
				stepsP2 = GAMESTATE:GetCurrentSteps(PLAYER_2)
				local song = GAMESTATE:GetCurrentSong();
				if song then 
					if stepsP2 ~= nil then
						local st = stepsP2:GetStepsType();
						local diff = stepsP2:GetDifficulty();
						local courseType = GAMESTATE:IsCourseMode() and SongOrCourse:GetCourseType() or nil;
						local cd = GetCustomDifficulty(st, diff, courseType);
						self:settext(THEME:GetString("CustomDifficulty",ToEnumShortString(diff)));
					else
						self:settext("")
					end
				else
					self:settext("")
				end
			  end
		};
		LoadFont("Common Normal") .. { 
			  InitCommand=function(self) self:uppercase(true):zoom(0.75):addy(-20):addx(143):diffuse(color("#000000")):maxwidth(130) end;
			  OnCommand=function(self) self:diffusealpha(0):smooth(0.2):diffusealpha(0.75) end;
			  OffCommand=function(self) self:linear(0.3):diffusealpha(0) end;
			  CurrentStepsP2ChangedMessageCommand=function(self) self:queuecommand("Set") end; 
			  PlayerJoinedMessageCommand=function(self) self:queuecommand("Set"):diffusealpha(0):linear(0.3):diffusealpha(0.75) end;
			  ChangedLanguageDisplayMessageCommand=function(self) self:queuecommand("Set") end;
			  SetCommand=function(self)
				stepsP2 = GAMESTATE:GetCurrentSteps(PLAYER_2)
				local song = GAMESTATE:GetCurrentSong();
				if song then 
					if stepsP2 ~= nil then
						local st = stepsP2:GetStepsType();
						local diff = stepsP2:GetDifficulty();
						local courseType = GAMESTATE:IsCourseMode() and SongOrCourse:GetCourseType() or nil;
						local cd = GetCustomDifficulty(st, diff, courseType);
						self:settext(THEME:GetString("StepsType",ToEnumShortString(st)));
					else
						self:settext("")
					end
				else
					self:settext("")
				end
			  end
		};
	};

t[#t+1] = StandardDecorationFromFileOptional("PaneDisplayTextP1","PaneDisplayTextP1");
t[#t+1] = StandardDecorationFromFileOptional("PaneDisplayTextP2","PaneDisplayTextP2");	

t[#t+1] = StandardDecorationFromTable("PercentScore"..ToEnumShortString(PLAYER_1), PercentScore(PLAYER_1));
t[#t+1] = StandardDecorationFromTable("PercentScore"..ToEnumShortString(PLAYER_2), PercentScore(PLAYER_2));
t[#t+1] = StandardDecorationFromTable("OverallMSDGrade"..ToEnumShortString(PLAYER_2), OverallMSDGrade(PLAYER_2));

end;


if not GAMESTATE:IsCourseMode() then
-- CD title
	local function CDTitleUpdate(self)
		local song = GAMESTATE:GetCurrentSong();
		local cdtitle = self:GetChild("CDTitle");
		local height = cdtitle:GetHeight();
		
		if song then
			if song:HasCDTitle() then
				cdtitle:visible(true);
				cdtitle:Load(song:GetCDTitlePath());
			else
				cdtitle:visible(false);
			end;
		else
			cdtitle:visible(false);
		end;
		
		self:zoom(scale(height,64,480,1,64/480))
	end;
	t[#t+1] = Def.ActorFrame {
		OnCommand=function(self) self:draworder(46):x(SCREEN_CENTER_X-420):y(SCREEN_CENTER_Y-147):zoom(0):sleep(0.5):decelerate(0.25):zoom(1):SetUpdateFunction(CDTitleUpdate) end;
		OffCommand=function(self) self:decelerate(0.3):zoomy(0) end;
		Def.Sprite {
			Name="CDTitle";
			OnCommand=function(self) self:draworder(46):zoom(0.75):diffusealpha(1):zoom(0):bounceend(0.35):zoom(0.75) end;
			BackCullCommand=function(self) self:diffuse(color("0.5,0.5,0.5,1")) end;
			OffCommand=function(self) self:decelerate(0.3):zoomy(0) end;
		};	
	};
end;

-- BPMDisplay
t[#t+1] = Def.ActorFrame {
    InitCommand=function(self) self:draworder(126):visible(not GAMESTATE:IsCourseMode()) end;
    OnCommand=function(self) self:diffusealpha(0):smooth(0.3):diffusealpha(1) end;
    OffCommand=function(self) self:linear(0.3):diffusealpha(0) end;
    LoadFont("Common Condensed") .. {
          InitCommand=function(self) self:horizalign(right):x(SCREEN_CENTER_X-198+69-66):y(SCREEN_CENTER_Y-76-6):diffuse(color("#512232")):horizalign(right):visible(not GAMESTATE:IsCourseMode()) end;
          OnCommand=function(self) self:queuecommand("Set") end;
          ChangedLanguageDisplayMessageCommand=function(self) self:queuecommand("Set") end;
          SetCommand=function(self)
              self:settext("BPM"):diffuse(ColorLightTone(StageToColor(curStage)));
              end;
    };
    StandardDecorationFromFileOptional("BPMDisplay","BPMDisplay");
};

t[#t+1] = StandardDecorationFromFileOptional("DifficultyList","DifficultyList");
t[#t+1] = StandardDecorationFromFileOptional("SongOptions","SongOptionsText") .. {
	ShowPressStartForOptionsCommand=THEME:GetMetric(Var "LoadingScreen","SongOptionsShowCommand");
	ShowEnteringOptionsCommand=THEME:GetMetric(Var "LoadingScreen","SongOptionsEnterCommand");
	HidePressStartForOptionsCommand=THEME:GetMetric(Var "LoadingScreen","SongOptionsHideCommand");
};

t[#t+1] = Def.ActorFrame{
	Def.Quad{
		InitCommand=function(self) self:draworder(160):FullScreen():diffuse(color("0,0,0,1")):diffusealpha(0) end;
		ShowPressStartForOptionsCommand=function(self) self:sleep(0.2):decelerate(0.5):diffusealpha(1) end;
	};
};

t[#t+1] = StandardDecorationFromFileOptional("AlternateHelpDisplay","AlternateHelpDisplay");


t[#t+1] = Def.ActorFrame {
    OffCommand=function(self) self:sleep(0.1):linear(0.2):diffusealpha(0) end;
    InitCommand=function(self) self:x(SCREEN_CENTER_X-84):visible(not GAMESTATE:IsCourseMode()) end;

	StandardDecorationFromFileOptional("StageDisplay","StageDisplay") .. {
		InitCommand=function(self) self:zoom(1) end;
	};
};

return t;