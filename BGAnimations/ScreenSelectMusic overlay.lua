local t = Def.ActorFrame {};

-- Rate Control and Chart Preview Module
local MIN_RATE = 0.05
local MAX_RATE = 3.0
local RATE_INCREMENT = 0.05
local chartPreviewEnabled = false

-- Function to get current rate
local function getCurrentRate()
    local so = GAMESTATE:GetSongOptionsObject("ModsLevel_Preferred")
    if so and so.MusicRate then
        return so:MusicRate()
    end
    return 1.0
end

-- Function to set rate (updates all 3 ModsLevel objects)
local function setRate(newRate)
    newRate = math.max(MIN_RATE, math.min(MAX_RATE, newRate))
    newRate = math.floor(newRate * 100 + 0.5) / 100

    local prefOpts = GAMESTATE:GetSongOptionsObject("ModsLevel_Preferred")
    local songOpts = GAMESTATE:GetSongOptionsObject("ModsLevel_Song")
    local curOpts = GAMESTATE:GetSongOptionsObject("ModsLevel_Current")

    if prefOpts and prefOpts.MusicRate then prefOpts:MusicRate(newRate) end
    if songOpts and songOpts.MusicRate then songOpts:MusicRate(newRate) end
    if curOpts and curOpts.MusicRate then curOpts:MusicRate(newRate) end

    MESSAGEMAN:Broadcast("RateChanged", {rate = newRate})
    return newRate
end

local function increaseRate()
    local currentRate = getCurrentRate()
    local newRate = currentRate + RATE_INCREMENT
    if newRate > MAX_RATE then return currentRate end
    return setRate(newRate)
end

local function decreaseRate()
    local currentRate = getCurrentRate()
    local newRate = currentRate - RATE_INCREMENT
    if newRate < MIN_RATE then return currentRate end
    return setRate(newRate)
end



local function getMouseWheelDirection(button)
    if not button then return nil end
    button = string.lower(tostring(button))
    if string.find(button, "mousewheel") and string.find(button, "up") then
        return "up"
    elseif string.find(button, "mousewheel") and string.find(button, "down") then
        return "down"
    end
    return nil
end

-- Input handler using CodeMessageCommand (Etterna standard)
local function codeMessageHandler(self, params)
    if not params or not params.Name then return end

    if params.Name == "NextRate" then
        local newRate = increaseRate()
        MESSAGEMAN:Broadcast("RateChanged", {rate = newRate})
    elseif params.Name == "PrevRate" then
        local newRate = decreaseRate()
        MESSAGEMAN:Broadcast("RateChanged", {rate = newRate})
    end
end

-- Input handler Actor using CodeMessageCommand
t[#t+1] = Def.Actor {
    CodeMessageCommand = codeMessageHandler,
    InputEventCommand=function(self, params)
        if not params or not params.DeviceInput then return end
        local direction = getMouseWheelDirection(params.DeviceInput.button)
        if direction then
            local screen = SCREENMAN:GetTopScreen()
            if screen then
                if direction == "up" and screen.MenuUp then
                    screen:MenuUp()
                elseif direction == "down" and screen.MenuDown then
                    screen:MenuDown()
                end
            end
        end
    end
};

-- Sort order
t[#t+1] = Def.ActorFrame {
    InitCommand=function(self) self:x(SCREEN_RIGHT-290):y(SCREEN_TOP+49) end;
    OffCommand=function(self) self:linear(0.3):diffusealpha(0) end;
	LoadActor(THEME:GetPathG("", "_sortFrame"))  .. {
	    InitCommand=function(self) self:diffusealpha(0.9):zoom(1.5) end;
		OnCommand=function(self)
			self:diffuse(ColorMidTone(ScreenColor(SCREENMAN:GetTopScreen():GetName())));
		end
	};

    LoadFont("Common Condensed") .. {
            InitCommand=function(self) self:zoom(1):diffuse(color("#FFFFFF")):diffusealpha(0.85):horizalign(left):addx(-115) end;
            OnCommand=function(self) self:queuecommand("Set") end;
            ChangedLanguageDisplayMessageCommand=function(self) self:queuecommand("Set") end;
            SetCommand=function(self)
                self:settext("SORT:");
                self:queuecommand("Refresh");
            end;
    };

    LoadFont("Common Condensed") .. {
          InitCommand=function(self) self:zoom(1):maxwidth(SCREEN_WIDTH):addx(115):diffuse(color("#FFFFFF")):uppercase(true):horizalign(right):maxwidth(157) end;
          OnCommand=function(self) self:queuecommand("Set") end;
          SortOrderChangedMessageCommand=function(self) self:queuecommand("Set") end;
          ChangedLanguageDisplayMessageCommand=function(self) self:queuecommand("Set") end;
          SetCommand=function(self)
               local sortorder = GAMESTATE:GetSortOrder();
               if sortorder then
					self:finishtweening();
					self:smooth(0.4);
					self:diffusealpha(0);
                    self:settext(SortOrderToLocalizedString(sortorder));
                    self:queuecommand("Refresh"):stoptweening():diffusealpha(0):smooth(0.3):diffusealpha(1)
				else
					self:settext("");
					self:queuecommand("Refresh");
               end
          end;
    };
};

-- Rate Display and Control
t[#t+1] = Def.ActorFrame {
    InitCommand=function(self)
        self:x(SCREEN_CENTER_X-228):y(SCREEN_CENTER_Y-220)
        self:visible(not GAMESTATE:IsCourseMode())
    end;

    OnCommand=function(self)
        self:diffusealpha(0):smooth(0.3):diffusealpha(1)
    end;

    OffCommand=function(self)
        self:linear(0.2):diffusealpha(0)
    end;

    RateChangedMessageCommand=function(self)
        local rateValue = self:GetChild("RateValue")
        if rateValue then
            rateValue:playcommand("Set")
        end
    end;

    -- Background quad
    Def.Quad {
        InitCommand=function(self)
            self:zoomto(468, 30):diffuse(color("#000000")):diffusealpha(0.7)
        end;
    };

    -- Rate label
    LoadFont("Common Condensed") .. {
        InitCommand=function(self)
            self:x(-200):zoom(1):diffuse(color("#FFFFFF")):horizalign(left)
            self:settext("RATE:")
        end;
    };

    -- Rate value display
    LoadFont("_overpass Score") .. {
        Name="RateValue";
        InitCommand=function(self)
            self:x(0):zoom(0.8):diffuse(color("#00BFFF")):horizalign(center)
            self:settext("1.00x")
        end;

        CurrentSongChangedMessageCommand=function(self) self:playcommand("Set") end;
        SetCommand=function(self)
            local so = GAMESTATE:GetSongOptionsObject("ModsLevel_Preferred")
            local rate = so and so.MusicRate and so:MusicRate() or 1.0
            self:settext(string.format("%.2fx", rate))
        end;
    };
};


-- Chart preview (loaded here so it renders above all decorations)
t[#t+1] = LoadActor("ScreenSelectMusic decorations/chartpreview")

return t
