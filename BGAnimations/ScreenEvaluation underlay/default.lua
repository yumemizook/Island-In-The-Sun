local t = Def.ActorFrame {};

-- A very useful table...
local eval_lines = {
	"W1",
	"W2",
	"W3",
	"W4",
	"W5",
	"Miss",
	"MaxCombo"
}

local eval_radar = {
	Types = { 'Holds', 'Rolls', 'Hands', 'Mines', 'Lifts' },
}

local grade_area_offset = 16
local fade_out_speed = 0.3
local fade_out_pause = 0.08

-- And a function to make even better use out of the table.
local function GetJLineValue(line, pl)
	if line == "Held" then
		return STATSMAN:GetCurStageStats():GetPlayerStageStats(pl):GetHoldNoteScores("HoldNoteScore_Held")
	elseif line == "MaxCombo" then
		return STATSMAN:GetCurStageStats():GetPlayerStageStats(pl):MaxCombo()
	else
		return STATSMAN:GetCurStageStats():GetPlayerStageStats(pl):GetTapNoteScores("TapNoteScore_" .. line)
	end
	return "???"
end

-- You know what, we'll deal with getting the overall scores with a function too.
local function GetPlScore(pl, scoretype)
	local pss = STATSMAN:GetCurStageStats():GetPlayerStageStats(pl)
	if not pss then return "0.00%" end
	local wife = pss:GetWifeScore()
	local primary_score = string.format("%.2f%%", wife * 100)
	if wife > 0.997 then
		primary_score = string.format("%.4f%%", wife * 100)
	end
	if primary_score == "100.0000%" then primary_score = "100%" end
	
	return primary_score
end

-- #################################################
-- That's enough functions; let's get this done.

-- Shared portion.
local mid_pane = Def.ActorFrame {
	OnCommand=function(self) self:diffusealpha(0):sleep(0.3):decelerate(0.4):diffusealpha(1) end;
	OffCommand=function(self) self:decelerate(0.3):diffusealpha(0) end;
	-- Song/course banner.
	Def.Sprite {
		InitCommand=function(self)
			local target = GAMESTATE:IsCourseMode() and GAMESTATE:GetCurrentCourse() or GAMESTATE:GetCurrentSong()
			if target and target:HasBanner() then
				self:Load(target:GetBannerPath())
			else
				self:Load(THEME:GetPathG("Common fallback", "banner"))
			end
			self:scaletoclipped(468,146):x(_screen.cx):y(_screen.cy-173):zoom(0.8)
		end
	},
	-- Banner frame.
	LoadActor("_bannerframe") .. {
		InitCommand=function(self) self:x(_screen.cx):y(_screen.cy-172):zoom(0.8) end
	}
}

-- Song or Course Title
if not GAMESTATE:IsCourseMode() then
	mid_pane[#mid_pane+1] = Def.BitmapText {
		Font="Common Fallback",
		InitCommand=function(self)
			self:x(_screen.cx):y(_screen.cy+188-6):diffuse(color("#512232")):shadowlength(1):zoom(0.75):maxwidth(500)
		end;
		OnCommand=function(self)
			local song = GAMESTATE:GetCurrentSong();
			if song then
				self:settext(song:GetDisplayMainTitle());
			else
				self:settext("");
			end;
			self:diffusealpha(0):sleep(1.0):decelerate(0.4):diffusealpha(1)
		end,
		OffCommand=function(self) self:decelerate(0.4):diffusealpha(0) end
	}
	mid_pane[#mid_pane+1] = Def.BitmapText {
		Font="Common Fallback",
		InitCommand=function(self)
			self:x(_screen.cx):y(_screen.cy+188+22-6):diffuse(color("#512232")):shadowlength(1):zoom(0.6):maxwidth(500)
		end;
		OnCommand=function(self)
			local song = GAMESTATE:GetCurrentSong();
			if song then
				self:settext(song:GetDisplaySubTitle());
			else
				self:settext("");
			end;
			self:diffusealpha(0):sleep(1.1):decelerate(0.4):diffusealpha(1)
		end,
		OffCommand=function(self) self:decelerate(0.4):diffusealpha(0) end
	}
else
	mid_pane[#mid_pane+1] = Def.BitmapText {
		Font="Common Fallback",
		InitCommand=function(self)
			self:x(_screen.cx):y(_screen.cy+188-6):diffuse(color("#512232")):shadowlength(1):zoom(0.75):maxwidth(500)
		end;
		OnCommand=function(self)
			local course = GAMESTATE:GetCurrentCourse()
			self:settext(course:GetDisplayFullTitle())
			self:diffusealpha(0):sleep(1.3):decelerate(0.4):diffusealpha(1)
		end,
		OffCommand=function(self) self:decelerate(0.4):diffusealpha(0) end
	}
end

-- Each line's text, and associated decorations.
for i, v in ipairs(eval_lines) do
	local spacing = 38*i
	local cur_line = "JudgmentLine_" .. v
	
	mid_pane[#mid_pane+1] = Def.ActorFrame{
		InitCommand=function(self) self:x(_screen.cx):y((_screen.cy/1.48)+(spacing)) end,
		Def.Quad {
			InitCommand=function(self) self:zoomto(400,36):diffuse(cur_line == "JudgmentLine_MaxCombo" and color("#FFFFFF") or GameColor.Judgment[cur_line] or color("#FFFFFF")):fadeleft(0.5):faderight(0.5) end;
			OnCommand=function(self)			
				self:diffusealpha(0):sleep(0.1 * i):decelerate(0.6):diffusealpha(1)
			end;
			OffCommand=function(self)			
				self:sleep(fade_out_pause * i):decelerate(fade_out_speed):diffusealpha(0)
			end;				
		};
	
		Def.BitmapText {
			Font = "_roboto condensed Bold 48px",
			InitCommand=function(self) self:zoom(0.6):diffuse(color("#000000")):settext(string.upper(THEME:GetString("JudgmentLine", v))) end;
			OnCommand=function(self)			
				self:diffusealpha(0):sleep(0.1 * i):decelerate(0.6):diffusealpha(0.8)
			end;
			OffCommand=function(self)			
				self:sleep(fade_out_pause * i):decelerate(fade_out_speed):diffusealpha(0)
			end;	
		}
	}
end

t[#t+1] = mid_pane

-- #################################################
-- Time to deal with all of the player stats. ALL OF THEM.

local eval_parts = Def.ActorFrame {}

for ip, p in ipairs(GAMESTATE:GetHumanPlayers()) do
	-- Some things to help positioning
	local step_count_offs = string.find(p, "P1") and -140 or 140
	local grade_parts_offs = string.find(p, "P1") and -320 or 320
	local pss = STATSMAN:GetCurStageStats():GetPlayerStageStats(p)
	local p_grade = "Grade_None"
	if pss then
		if GetGradeFromPercent then
			p_grade = GetGradeFromPercent(pss:GetWifeScore())
		else
			p_grade = pss:GetGrade()
		end
	end
	
	-- Step counts.
	for i, v in ipairs(eval_lines) do
		local spacing = 38*i
		eval_parts[#eval_parts+1] = Def.BitmapText {
			Font = "_overpass 36px",
			InitCommand=function(self) self:x(_screen.cx + step_count_offs):y((_screen.cy/1.48)+(spacing)):diffuse(ColorDarkTone(PlayerColor(p))):zoom(0.75):diffusealpha(1.0):shadowlength(1):maxwidth(120) end,
			OnCommand=function(self)
				self:settext(GetJLineValue(v, p))
				if string.find(p, "P1") then
					self:horizalign(right)
				else
					self:horizalign(left)
				end
				self:diffusealpha(0):sleep(0.1 * i):decelerate(0.6):diffusealpha(1)
			end;
			OffCommand=function(self)			
				self:sleep(fade_out_pause * i):decelerate(fade_out_speed):diffusealpha(0)
			end;	
		}
	end

	-- Letter grade and associated parts.
	eval_parts[#eval_parts+1] = Def.ActorFrame{
		InitCommand=function(self) self:x(_screen.cx + grade_parts_offs):y(_screen.cy/1.91) end,
		
		--Containers
		Def.Quad {
			InitCommand=function(self) self:zoomto(190,115):diffuse(ColorLightTone(PlayerColor(p))):diffusebottomedge(color("#FEEFCA")) end,
			OnCommand=function(self)
			    self:diffusealpha(0):decelerate(0.4):diffusealpha(0.5)
			end,
			OffCommand=function(self) self:decelerate(0.3):diffusealpha(0) end
		},
		
		Def.Quad {
			InitCommand=function(self) self:vertalign(top):y(60+grade_area_offset):zoomto(190,136):diffuse(color("#fce1a1")) end,
			OnCommand=function(self)
			    self:diffusealpha(0):decelerate(0.4):diffusealpha(0.4)
			end,
			OffCommand=function(self) self:decelerate(0.3):diffusealpha(0) end
		},
		
		Def.BitmapText {
			Font = "_roboto condensed Bold 48px",
			InitCommand=function(self) self:zoom(1):shadowlength(1) end;
			OnCommand=function(self)
			        self:diffusealpha(0):zoom(1.5):sleep(0.63):decelerate(0.4):zoom(1):diffusealpha(1)
					self:settext(GetGradeString(p_grade))
					self:diffuse(GetGradeColor(p_grade))
					
					local pss = STATSMAN:GetCurStageStats():GetPlayerStageStats(p)
					if pss.GetStageAward and pss:GetStageAward() then
					  self:sleep(0.1):decelerate(0.4):addy(-12);
					else
					  self:addy(0);
					end;
			end;
			OffCommand=function(self) self:decelerate(0.3):diffusealpha(0) end;			
		},
		
		Def.BitmapText {
			Font = "_roboto condensed 24px",
			InitCommand=function(self) self:diffuse(Color.White):zoom(1):addy(38):maxwidth(160):uppercase(true):diffuse(ColorDarkTone(PlayerDarkColor(p))):diffusetopedge(ColorMidTone(PlayerColor(p))):shadowlength(1) end,
			OnCommand=function(self)
				local pss = STATSMAN:GetCurStageStats():GetPlayerStageStats(p)
				if pss.GetStageAward and pss:GetStageAward() then
					self:settext(THEME:GetString( "StageAward", ToEnumShortString(pss:GetStageAward()) ))
					self:diffusealpha(0):zoomx(0.5):sleep(1):decelerate(0.4):zoomx(1):diffusealpha(1)
				end
			end;
			OffCommand=function(self) self:decelerate(0.3):diffusealpha(0) end;
		}
	}
	
		
	-- Primary score.
	eval_parts[#eval_parts+1] = Def.BitmapText {
		Font = "_overpass 36px",
		InitCommand=function(self) self:horizalign(center):x(_screen.cx + (grade_parts_offs)):y((_screen.cy-59)+grade_area_offset):diffuse(ColorMidTone(PlayerColor(p))):zoom(1):shadowlength(1):maxwidth(180) end,
		OnCommand=function(self)
			self:settext(GetPlScore(p, "primary")):diffusealpha(0):sleep(0.5):decelerate(0.3):diffusealpha(1)
		end;
		OffCommand=function(self)
			self:decelerate(0.3):diffusealpha(0)
		end;
	}

	-- Clear Type text
	eval_parts[#eval_parts+1] = Def.BitmapText {
		Font = "Common Condensed",
		InitCommand=function(self) self:horizalign(center):x(_screen.cx + (grade_parts_offs)):y((_screen.cy-34)+grade_area_offset):zoom(0.8):shadowlength(1):maxwidth(180) end,
		OnCommand=function(self)
			local pss = STATSMAN:GetCurStageStats():GetPlayerStageStats(p)
			local score = pss and pss:GetHighScore() or nil
			if getClearTypeFromScore ~= nil then
				local clearText = getClearTypeFromScore(p, score, 0)
				local clearColor = getClearTypeFromScore(p, score, 2)
				self:settext(clearText)
				if clearColor ~= nil then
					self:diffuse(clearColor)
				end
			else
				self:settext("")
			end
			self:diffusealpha(0):sleep(0.5):decelerate(0.3):diffusealpha(1)
		end;
		OffCommand=function(self)
			self:decelerate(0.3):diffusealpha(0)
		end;
	}
	
	eval_parts[#eval_parts+1] = Def.BitmapText {
		Font = "Common Condensed",
		InitCommand=function(self) self:horizalign(center):x(_screen.cx + (grade_parts_offs)):y((_screen.cy-50)+56+grade_area_offset):diffuse(ColorDarkTone(PlayerColor(p))):zoom(0.75):shadowlength(1):maxwidth(180) end,
		OnCommand=function(self)
			local record = STATSMAN:GetCurStageStats():GetPlayerStageStats(p):GetPersonalHighScoreIndex()
			local hasPersonalRecord = record ~= -1
			self:visible(hasPersonalRecord);
			local text = string.format(THEME:GetString("ScreenEvaluation", "PersonalRecord"), record+1)
			self:settext(text)
			self:diffusealpha(0):sleep(0.6):decelerate(0.3):diffusealpha(0.9)
		end;
		OffCommand=function(self)
			self:sleep(0.1):decelerate(0.3):diffusealpha(0)
		end;
	}
	
	-- Other stats (holds, mines, etc.)
	for i, rc_type in ipairs(eval_radar.Types) do
		local performance = STATSMAN:GetCurStageStats():GetPlayerStageStats(p):GetRadarActual():GetValue( "RadarCategory_"..rc_type )
		local possible = STATSMAN:GetCurStageStats():GetPlayerStageStats(p):GetRadarPossible():GetValue( "RadarCategory_"..rc_type )
		local label = THEME:GetString("RadarCategory", rc_type)
	
		eval_parts[#eval_parts+1] = Def.ActorFrame {
			InitCommand=function(self)
				self:x(_screen.cx + (grade_parts_offs))
				self:y((_screen.cy + 104 - 32) + (i-1)*32)
			end;
			OnCommand=function(self)			
				self:diffusealpha(0):sleep(0.1 * i):decelerate(0.5):diffusealpha(1)
			end;
			OffCommand=function(self)			
			self:sleep(0.13 * i):decelerate(0.6):diffusealpha(0)
			end;	
				Def.Quad {
					InitCommand=function(self) self:zoomto(190,28):diffuse(color("#fce1a1")):diffusealpha(0.4) end;
				};
				Def.BitmapText {
					Font = "Common Condensed",
					InitCommand=function(self) self:zoom(0.8):x(-80):horizalign(left):diffuse(color("0,0,0,0.75")):shadowlength(1) end,
					BeginCommand=function(self)
						self:settext(label .. ":")
					end
				};
				Def.BitmapText {
					Font = "_overpass 36px",
					InitCommand=function(self) self:zoom(0.5):x(83):horizalign(right):maxwidth(200):diffuse(ColorDarkTone(PlayerColor(p))):shadowlength(1) end,
					BeginCommand=function(self)
						self:settext(performance .. "/" .. possible)
					end
				};
		};
	end;
	
	-- Options
	eval_parts[#eval_parts+1] = Def.BitmapText {
		Font = "Common Condensed",
		InitCommand=function(self) self:horizalign(center):vertalign(top):x(_screen.cx + (grade_parts_offs)):y((_screen.cy+196+43)):wrapwidthpixels(240):diffuse(ColorDarkTone(PlayerColor(p))):zoom(0.75):shadowlength(1) end,
		OnCommand=function(self)
			self:settext(GAMESTATE:GetPlayerState(p):GetPlayerOptionsString(0))
			self:diffusealpha(0):sleep(0.8):decelerate(0.6):diffusealpha(1)
			end;				
		OffCommand=function(self)
			self:sleep(0.1):decelerate(0.3):diffusealpha(0)
		end;
		};
end

t[#t+1] = eval_parts


-- todo: replace.
if GAMESTATE:IsHumanPlayer(PLAYER_1) == true then
	if GAMESTATE:IsCourseMode() == false then
	-- Difficulty banner
	local grade_parts_offs = -320
	t[#t+1] = Def.ActorFrame {
	  InitCommand=function(self) self:horizalign(center):x(_screen.cx + grade_parts_offs):y(_screen.cy-96+grade_area_offset):visible(not GAMESTATE:IsCourseMode()) end;
	  OnCommand=function(self) self:zoomx(0.3):diffusealpha(0):sleep(0.5):decelerate(0.4):zoomx(1):diffusealpha(1) end;
	  OffCommand=function(self) self:decelerate(0.4):diffusealpha(0) end;
	  LoadFont("Common Fallback") .. {
			InitCommand=function(self) self:zoom(1):horizalign(center):shadowlength(1) end;
			OnCommand=function(self) self:playcommand("Set") end;
			CurrentStepsP1ChangedMessageCommand=function(self) self:playcommand("Set") end;
			ChangedLanguageDisplayMessageCommand=function(self) self:playcommand("Set") end;
			SetCommand=function(self)
			stepsP1 = GAMESTATE:GetCurrentSteps(PLAYER_1)
			local song = GAMESTATE:GetCurrentSong();
			  if song then
				if stepsP1 ~= nil then
				  local st = stepsP1:GetStepsType();
				  local diff = stepsP1:GetDifficulty();
				  local courseType = GAMESTATE:IsCourseMode() and SongOrCourse:GetCourseType() or nil;
				  local cdp1 = GetCustomDifficulty(st, diff, courseType);
				  self:settext(string.upper(THEME:GetString("CustomDifficulty",ToEnumShortString(diff))) .. "  " .. stepsP1:GetMeter());
				  self:diffuse(ColorDarkTone(CustomDifficultyToColor(cdp1)));				  
				else
				  self:settext("")
				end
			  else
				self:settext("")
			  end
			end
		};
	  };
	end;

end;


if GAMESTATE:IsHumanPlayer(PLAYER_2) == true then

	if GAMESTATE:IsCourseMode() == false then
	local grade_parts_offs = 320	
	t[#t+1] = Def.ActorFrame {
	  InitCommand=function(self) self:horizalign(center):x(_screen.cx + grade_parts_offs):y(_screen.cy-96+grade_area_offset):visible(not GAMESTATE:IsCourseMode()) end;
	  OnCommand=function(self) self:zoomx(0.3):diffusealpha(0):sleep(0.5):decelerate(0.4):zoomx(1):diffusealpha(1) end;
	  OffCommand=function(self) self:decelerate(0.4):diffusealpha(0) end;
	  LoadFont("Common Fallback") .. {
			InitCommand=function(self) self:zoom(1):horizalign(center):shadowlength(1) end;
			OnCommand=function(self) self:playcommand("Set") end;
			CurrentStepsP2ChangedMessageCommand=function(self) self:playcommand("Set") end;
			ChangedLanguageDisplayMessageCommand=function(self) self:playcommand("Set") end;
			SetCommand=function(self)
			stepsP2 = GAMESTATE:GetCurrentSteps(PLAYER_2)
			local song = GAMESTATE:GetCurrentSong();
			  if song then
				if stepsP2 ~= nil then
				  local st = stepsP2:GetStepsType();
				  local diff = stepsP2:GetDifficulty();
				  local courseType = GAMESTATE:IsCourseMode() and SongOrCourse:GetCourseType() or nil;
				  local cdp2 = GetCustomDifficulty(st, diff, courseType);
				  self:settext(string.upper(THEME:GetString("CustomDifficulty",ToEnumShortString(diff))) .. "  " .. stepsP2:GetMeter());
				  self:diffuse(ColorDarkTone(CustomDifficultyToColor(cdp2)));				  
				else
				  self:settext("")
				end
			  else
				self:settext("")
			  end
			end
		};
	  };
	  
	 end; 

end;

t[#t+1] = StandardDecorationFromFileOptional("LifeDifficulty","LifeDifficulty");
t[#t+1] = StandardDecorationFromFileOptional("TimingDifficulty","TimingDifficulty");

if (gameplay_pause_count or 0) > 0 then
	t[#t+1]= Def.BitmapText{
		Font= "Common Italic Condensed",
		Text= THEME:GetString("PauseMenu", "pause_count") .. ": " .. gameplay_pause_count,
		InitCommand=function(self) self:x(SCREEN_CENTER_X):y(SCREEN_CENTER_Y-130):shadowlength(1):maxwidth(140) end;
		OnCommand=function(self)
			self:diffuse(color("#FF0000")):diffusebottomedge(color("#512232")):zoom(0.8);
			self:diffusealpha(0):sleep(1.5):smooth(0.3):diffusealpha(1);
		end;
		OffCommand=function(self) self:sleep(0.2):decelerate(0.3):diffusealpha(0) end;
	}
end

return t;