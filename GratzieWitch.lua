
local app = select(2, ...);
local L = app.L;

--[[
 --
 -- General Utility stuff
 --
--]]

app.print = function(self, msg, ...)
    self:_print("", msg, ...);
end
app.log = function(self, msg, ...)
    if self.Settings:Get("Debug", "Enabled") then
        self:_print("DEBUG ", msg, ...);
    end
end
app._print = function(self, prefix, msg, ...)
    local args = {...};
    local lines = { strsplit("\n", type(msg) == "string" and msg or tostring(msg)) };

    for _,line in ipairs(lines) do
        print(string.format("%s[%s]: %s", prefix, L["TITLE"], line));
    end

    if args and #args > 0 then
        self:_print(prefix, unpack(args));
    end
end
app.stringify = function(t)
    if type(t) == "table" then
        local text = "{ ";
        local first = true;

        for k,v in pairs(t) do
            if not first then
                text = text .. ", ";
            end

            first = false;
            text = text .. string.format("[%s] = %s", app.stringify(k), app.stringify(v));
        end

        text = text .. " }";

        return text;
    elseif type(t) == "boolean" then
        return t and "true" or "false"
    elseif type(t) == "number" then
        return "" .. t;
    elseif type(t) == "string" then
        return app.stringEscape(t);
    elseif type(t) == "function" then
        if debug then
            local info = debug.getinfo(t, "S");

            if info.what == "Lua" then
                local where, _ = info.source:gsub("(@)(.*" .. app:GetName() .. ")(.*)", "%1%3");

                return string.format("<function%s:%s>", where, info.linedefined);
            else
                return "<C function:?>";
            end
        else
            return "<function>";
        end
    elseif type(t) == "nil" then
        return "nil";
    end
end

app.Windows = {};
app.RegisterWindow = function(self, suffix, window)
    self.Windows[suffix] = window;
end
app.CreateWindow = function(self, suffix, parent)
    local WindowCreator = {
        ["WorldQuestTracker"] = app.WorldQuestTracker.CreateWorldQuestTrackerFrame;
    };

    if WindowCreator[suffix] then
        return WindowCreator[suffix](suffix, parent or UIParent);
    else
        return nil;
    end
end
app.GetWindow = function(self, suffix, parent)
    local window = self.Windows[suffix];

    if not window then
        window = self:CreateWindow(suffix, parent);
        self.Windows[suffix] = window;
    end

    return window;
end

app.stringEscape = function(str)
    return string.gsub(string.format("%q", str), "\n", "n");
end
app.stringTrim = function(str)
    return (string.gsub(str, "^%s*(.-)%s*$", "%1"));
end
app.eliminateEmptyStrings = function(list)
    local result = {};

    for i,s in ipairs(list) do
        if s ~= "" then
            table.insert(result, s);
        end
    end

    return result;
end

local createSlashCommand = (function()
    local function parseSlashCommandArgs(cmd)
        return app.eliminateEmptyStrings({ strsplit(" ", cmd) });
    end

    return function(func, id, ...)
        local slashes = { ... };
        if #slashes == 0 then
            return; -- cant create slash command without slashes
        end

        if type(id) ~= "string" or id == "" then
            return; -- need id that is a non-empty string
        end

        for i,slash in ipairs(slashes) do
            setglobal(string.format("SLASH_%s%d", id, i), slash);
        end
        _G.SlashCmdList[id] = function(cmd, msgBox)
            func(parseSlashCommandArgs(cmd), msgBox);
        end
    end
end)();

local function gratz_slashhandler(args, msgbox)
    app:log("You typed '/gratz' or something similar.");

    app.Settings:Open();
    --[[
    if #args > 0 then
        local cmd = string.lower(args[1]);

        if cmd == "" or cmd == "main" then
            app:GetWindow("WorldQuestTracker"):Toggle();
        elseif cmd == "op" or cmd == "option" or cmd == "options" then
        elseif cmd == "help" then
            if #args > 1 and string.lower(args[2]) == "advanced" then
                app:print(L["HELP_ADVANCED"]);
            else
                app:print(L["HELP"]);
            end
        elseif cmd == "dump" then
            if app.Settings:Get("Debug", "Enabled") then
                app:log(string.format(L["MESSAGE_GENERAL_DUMP"], app.stringify(app)));
            else
                app:print(L["MESSAGE_DEBUG_DISABLED"]);
            end
        elseif cmd == "debug" then
            local value = not app.Settings:Get("Debug", "Enabled");

            app.Settings:Set("Debug", "Enabled", value);
            app:print(string.format(L["MESSAGE_DEBUG_TOGGLE"], tostring(value)));
        else
            app:print(string.format(L["ERROR_UNKNOWN_COMMAND"], cmd));
        end
    else
        app:GetWindow("WorldQuestTracker"):Toggle();
    end
    ]]
end

createSlashCommand(gratz_slashhandler, "GratzieWitch", "/gratz");

app:RegisterEvent("ADDON_LOADED", "GratzieWitch", function(addon)
    if addon ~= app:GetName() then
        return;
    end

    app.Version = C_AddOns.GetAddOnMetadata(app:GetName(), "Version");
    app.Settings:Initialize();

    app:log(L["MESSAGE_DEBUG_GREETING"]);

    app:UnregisterEvent("ADDON_LOADED", "GratzieWitch");
end);

app.lastSeenAchievement = -1;
app.lastUpdate = -1;


app.findAchievementIdFromString = function(self, text)
    local startind, endind, achievementid = string.find(text, ".*%\124Hachievement:(%d+):.*");

    if achievementid ~= nil then
        return tonumber(achievementid);
    else
        return -1;
    end
end

local ignoredAchievements = {
    5892, -- United Nations (Guild)
    7844, -- Ambassadors (Guild)
    7843, -- Diplomacy (Guild)
    5145, -- Dungeon Diplomat (Guild)
};

local function tableToSet(table)
    local set = {};

    for i = 1,#table do
        set[table[i]] = true;
    end

    return set;
end

app.ignoredAchievements = tableToSet(ignoredAchievements);

app:RegisterUpdate("GratzieWitch", function()
    local currentTime = GetTime();

    app.lastUpdate = app.lastUpdate or GetTime();
    if app.lastUpdate >= currentTime - (app.Settings:Get("Debug", "UpdateThreshold") / 1000) then
        return false;
    end
    app.lastUpdate = currentTime;

    if app.lastSeenAchievement ~= -1 and app.lastSeenAchievement <= currentTime - app.Settings:Get("General", "GratzDelay") then
        SendChatMessage(app.Settings:Get("General", "GratzMessage"), "GUILD");
        app.lastSeenAchievement = -1;
    end
end);

app:RegisterEvent("CHAT_MSG_GUILD_ACHIEVEMENT", "GratzieWitch", function(text, playername)
    if text == nil or playername == nil then
        return false;
    end

    local achievementid = app:findAchievementIdFromString(text);

    if app.ignoredAchievements[achievementid] then
        return false;
    end

    local name,server = UnitFullName("player");
    local guild, _, _, _ = GetGuildInfo("player");

    if playername == guild and app.Settings:Get("General", "IgnoreGuildAchievements") then
        app:log("Ignored guild achievement because we're configured to.");

        return false;
    end

    local fullOwnCharacterName = name.."-"..server;

    if playername == fullOwnCharacterName then
        app:log("Ignored own achievement.");

        return false;
    end

    if IsChatAFK() and app.Settings:Get("General", "AfkProtection") then
        app:log("Ignored achievement because we're afk.");

        return false;
    end

    if event == "CHAT_MSG_GUILD_ACHIEVEMENT" then
        app:log("Triggered a gratz because there is a valid achievement!");

        PlaySoundFile("Interface/AddOns/GratzieWitch/Sounds/wlaugh.ogg", "master");
        aura_env.lastSeenAchievement = GetTime();
    end

    return false;
end);
