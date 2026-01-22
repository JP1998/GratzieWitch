
local app = select(2, ...);
local L = app.L;

local initialized = false;

app.Settings = {};
local settings = app.Settings;

local settingsFrame = CreateFrame("FRAME", app:GetName() .. "-Settings", UIParent);
settings.Frame = settingsFrame;

settingsFrame.name = app:GetName();
settingsFrame.MostRecentTab = nil;
settingsFrame.Tabs = {};
settingsFrame.ModifierKeys = { "None", "Shift", "Ctrl", "Alt" };

local mainCategory = Settings.RegisterCanvasLayoutCategory(settingsFrame, settingsFrame.name, settingsFrame.name);
mainCategory.ID = settingsFrame.name;
Settings.RegisterAddOnCategory(mainCategory);


settings.Open = function(self)
    -- Open the Options menu.
    if not SettingsPanel:IsVisible() then
        SettingsPanel:Show();
    end

    Settings.OpenToCategory(app:GetName());
end

local SettingsBase = {
    ["Debug"] = {
        ["Enabled"] = false,
        ["UpdateThreshold"] = 50
    },
    ["General"] = {
        ["GratzDelay"] = 1,
        ["GratzMessage"] = "Gratz!",
        ["AfkProtection"] = true,
        ["IgnoreGuildAchievements"] = true
    }
};
local OnClickForTab = function(self)
    local id = self:GetID();
    local parent = self:GetParent();
    
    PanelTemplates_SetTab(parent, id);
    
    for i,tab in ipairs(parent.Tabs) do
        if i == id then
            for j,o in ipairs(tab.objects) do
                o:Show();
            end
        else
            for j,o in ipairs(tab.objects) do
                o:Hide();
            end
        end
    end
end;
settings.Initialize = function(self)
    PanelTemplates_SetNumTabs(self.Frame, #self.Frame.Tabs);

    if not GratzieWitchSettings then
        GratzieWitchSettings = CopyTable(SettingsBase);
    end

    settings.Data = GratzieWitchSettings;

    self.Frame:Refresh();

    initialized = true;
end
settings.Get = function(self, category, option)
    if category == nil then
        return GratzieWitchSettings;
    elseif option == nil then
        return GratzieWitchSettings and GratzieWitchSettings[category];
    else
        return GratzieWitchSettings and GratzieWitchSettings[category][option];
    end
end
settings.Set = function(self, category, option, value)
    GratzieWitchSettings[category][option] = value;

    self.Frame:Refresh();
end
settingsFrame.AddObject = function(self, obj)
    if not self.objects then
        self.objects = {};
    end

    table.insert(self.objects, obj);
end
settingsFrame.Refresh = function(self)
    for i,obj in ipairs(self.objects) do
        if obj.OnRefresh then
            obj:OnRefresh();
        end
    end
end
settingsFrame.CreateCheckBox = function(self, parent, text, OnRefresh, OnClick)
    local cb = CreateFrame("CheckButton", self:GetName() .. "-" .. text, parent, "InterfaceOptionsCheckButtonTemplate");

    cb:SetScript("OnClick", OnClick);
    cb.OnRefresh = OnRefresh;
    cb.Text:SetText(text);
    cb:SetHitRectInsets(0,0 - cb.Text:GetWidth(),0,0);
    cb:Show();

    return cb;
end
settingsFrame.CreateTab = function(self, text, scroll)
    local id = #self.Tabs + 1;

    local settingsPanel;
    local subcategoryPanel;

    if scroll then
        local scrollFrame = CreateFrame("ScrollFrame", self:GetName() .. "-Tab" .. id .. "-Scroll", self, "ScrollFrameTemplate");
        settingsPanel = CreateFrame("Frame", self:GetName() .. "-Tab" .. id);
        
        scrollFrame:SetScrollChild(settingsPanel);
        settingsPanel:SetID(id);
        settingsPanel:SetWidth(1);    -- This is automatically defined, so long as the attribute exists at all
        settingsPanel:SetHeight(1);   -- This is automatically defined, so long as the attribute exists at all

        -- Move the scrollbar to its proper position (only needed for subcategories)
        scrollFrame.ScrollBar:ClearPoint("RIGHT");
        scrollFrame.ScrollBar:SetPoint("RIGHT", -36, 0);

        scrollFrame.Content = settingsPanel;

        -- Create the nested subcategory
        subcategoryPanel = scrollFrame;
    else
        settingsPanel = CreateFrame("Frame", self:GetName() .. "-Tab" .. id);
        
        settingsPanel:SetID(id);

        subcategoryPanel = settingsPanel;
    end

    subcategoryPanel.name = text;
    subcategoryPanel.parent = app:GetName();

    local subcategory = Settings.RegisterCanvasLayoutSubcategory(mainCategory, subcategoryPanel, text)

    table.insert(self.Tabs, settingsPanel);

    return subcategoryPanel;
end

local f = settingsFrame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge");
f:SetPoint("TOPLEFT", settingsFrame, "TOPLEFT", 12, -12);
f:SetJustifyH("LEFT");
f:SetText(L["TITLE"]);
f:SetScale(1.5);
f:Show();
settingsFrame.title = f;

f = settingsFrame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge");
f:SetPoint("TOPRIGHT", settingsFrame, "TOPRIGHT", -12, -12);
f:SetJustifyH("RIGHT");
f:SetText("v" .. C_AddOns.GetAddOnMetadata(app:GetName(), "Version"));
f:Show();
settingsFrame.version = f;

local GratzDelayLabel = settingsFrame:CreateFontString(nil, "ARTWORK", "GameFontWhite");
GratzDelayLabel:SetPoint("TOPLEFT", settingsFrame.title, "BOTTOMLEFT", 4, -18);
GratzDelayLabel:SetWidth(180);
GratzDelayLabel:SetJustifyH("LEFT");
GratzDelayLabel:SetText("Gratz delay (in seconds)"); -- TODO: Extract string
settingsFrame:AddObject(GratzDelayLabel);
GratzDelayLabel:Show();

local GratzDelayEditBox = CreateFrame("EditBox", "GratzDelay-EditBox", settingsFrame, "InputBoxTemplate");
GratzDelayEditBox:SetFontObject("GameFontWhite");
GratzDelayEditBox:SetPoint("TOPLEFT", GratzDelayLabel, "BOTTOMLEFT", 0, 0);
GratzDelayEditBox:SetPoint("RIGHT", GratzDelayLabel, "RIGHT", 0, 0);
GratzDelayEditBox:SetHeight(18);
GratzDelayEditBox:SetAutoFocus(false);
GratzDelayEditBox:SetMultiLine(false);
GratzDelayEditBox:SetNumeric(true);
GratzDelayEditBox.OnRefresh = function(self)
    local gratzdelay = settings:Get("General", "GratzDelay");

    if gratzdelay ~= nil and type(gratzdelay) == "number" then
        self:SetNumber(gratzdelay);

        if not GratzDelayEditBox.Initialized then
            GratzDelayEditBox:SetCursorPosition(0);
            GratzDelayEditBox.Initialized = true;
        end
    end
end;
GratzDelayEditBox:SetScript("OnTextChanged", function(self)
    if initialized then
        if self:GetNumber() <= 60 and self:GetNumber() >= 1 then
            settings:Set("General", "GratzDelay", self:GetNumber());
        else
            self:SetNumber(settings:Get("General", "GratzDelay"));
        end
    end
end);
settingsFrame:AddObject(GratzDelayEditBox);
GratzDelayEditBox:OnRefresh();
GratzDelayEditBox:Show();

local GratzMessageLabel = settingsFrame:CreateFontString(nil, "ARTWORK", "GameFontWhite");
GratzMessageLabel:SetPoint("TOPLEFT", GratzDelayLabel, "TOPRIGHT", 12, 0);
GratzMessageLabel:SetJustifyH("LEFT");
GratzMessageLabel:SetText("Gratz Message"); -- TODO: Extract string
settingsFrame:AddObject(GratzMessageLabel);
GratzMessageLabel:Show();

local GratzMessageEditBox = CreateFrame("EditBox", "GratzMessage-EditBox", settingsFrame, "InputBoxTemplate");
GratzMessageEditBox:SetFontObject("GameFontWhite");
GratzMessageEditBox:SetPoint("TOPLEFT", GratzDelayEditBox, "TOPRIGHT", 12, 0);
GratzMessageEditBox:SetPoint("RIGHT", settingsFrame, "RIGHT", -32, 0);
GratzMessageEditBox:SetHeight(18);
GratzMessageEditBox:SetAutoFocus(false);
GratzMessageEditBox:SetMultiLine(false);
GratzMessageEditBox.OnRefresh = function(self)
    local gratzmessagestring = settings:Get("General", "GratzMessage");

    if gratzmessagestring ~= nil and type(gratzmessagestring) == "string" then
        self:SetText(gratzmessagestring);

        if not GratzMessageEditBox.Initialized then
            GratzMessageEditBox:SetCursorPosition(0);
            GratzMessageEditBox.Initialized = true;
        end
    end
end;
GratzMessageEditBox:SetScript("OnTextChanged", function(self)
    if initialized then
        settings:Set("General", "GratzMessage", self:GetText());
    end
end);
settingsFrame:AddObject(GratzMessageEditBox);
GratzMessageEditBox:OnRefresh();
GratzMessageEditBox:Show();

local AfkProtectionCheckbox = settingsFrame:CreateCheckBox(settingsFrame, "Disable Gratz messages while afk", -- TODO: Extract string
        function(self) -- OnRefresh
            self:SetChecked(settings:Get("General", "AfkProtection"));
        end,
        function(self) -- OnClick
            settings:Set("General", "AfkProtection", self:GetChecked());
        end);
AfkProtectionCheckbox:SetPoint("TOPLEFT", GratzDelayEditBox, "BOTTOMLEFT", 0, -4);
settingsFrame:AddObject(AfkProtectionCheckbox);
AfkProtectionCheckbox:Show();

local IgnoreGuildAchievementsCheckbox = settingsFrame:CreateCheckBox(settingsFrame, "Ignore Guild achievements", -- TODO: Extract string
        function(self) -- OnRefresh
            self:SetChecked(settings:Get("General", "IgnoreGuildAchievements"));
        end,
        function(self) -- OnClick
            settings:Set("General", "IgnoreGuildAchievements", self:GetChecked());
        end);
IgnoreGuildAchievementsCheckbox:SetPoint("TOPLEFT", AfkProtectionCheckbox, "BOTTOMLEFT", 0, -4);
settingsFrame:AddObject(IgnoreGuildAchievementsCheckbox);
IgnoreGuildAchievementsCheckbox:Show();

local UpdateThresholdLabel = settingsFrame:CreateFontString(nil, "ARTWORK", "GameFontWhite");
UpdateThresholdLabel:SetPoint("TOPLEFT", IgnoreGuildAchievementsCheckbox, "BOTTOMLEFT", 0, -24);
UpdateThresholdLabel:SetWidth(240);
UpdateThresholdLabel:SetJustifyH("LEFT");
UpdateThresholdLabel:SetText("Update threshold"); -- TODO: Extract string
settingsFrame:AddObject(UpdateThresholdLabel);
UpdateThresholdLabel:Show();

local UpdateThresholdEditBox = CreateFrame("EditBox", "UpdateThreshold-EditBox", settingsFrame, "InputBoxTemplate");
UpdateThresholdEditBox:SetFontObject("GameFontWhite");
UpdateThresholdEditBox:SetPoint("TOPLEFT", UpdateThresholdLabel, "BOTTOMLEFT", 0, 0);
UpdateThresholdEditBox:SetPoint("RIGHT", UpdateThresholdLabel, "RIGHT", 0, 0);
UpdateThresholdEditBox:SetHeight(18);
UpdateThresholdEditBox:SetAutoFocus(false);
UpdateThresholdEditBox:SetMultiLine(false);
UpdateThresholdEditBox:SetNumeric(true);
UpdateThresholdEditBox.OnRefresh = function(self)
    local updatethreshold = settings:Get("Debug", "UpdateThreshold");

    if updatethreshold ~= nil and type(updatethreshold) == "number" then
        self:SetNumber(updatethreshold);

        if not GratzDelayEditBox.Initialized then
            GratzDelayEditBox:SetCursorPosition(0);
            GratzDelayEditBox.Initialized = true;
        end
    end
end;
UpdateThresholdEditBox:SetScript("OnTextChanged", function(self)
    if initialized then
        if self:GetNumber() <= 1000 and self:GetNumber() >= 10 then
            settings:Set("Debug", "UpdateThreshold", self:GetNumber());
        else
            self:SetNumber(settings:Get("Debug", "UpdateThreshold"));
        end
    end
end);
settingsFrame:AddObject(UpdateThresholdEditBox);
UpdateThresholdEditBox:OnRefresh();
UpdateThresholdEditBox:Show();

local DebugCheckbox = settingsFrame:CreateCheckBox(settingsFrame, "Debug Mode", -- TODO: Extract string
function(self) -- OnRefresh
    self:SetChecked(settings:Get("Debug", "Enabled"));
end,
function(self) -- OnClick
    settings:Set("Debug", "Enabled", self:GetChecked());
end);
DebugCheckbox:SetPoint("TOPLEFT", UpdateThresholdEditBox, "BOTTOMLEFT", 0, -4);
settingsFrame:AddObject(DebugCheckbox);
DebugCheckbox:Show();

--[[
    Mailer Settings tab
]]--
--[[
(function()
    local scroll = settingsFrame:CreateTab(L["OPTIONS_MAILER_HEADER"], true);
    local tab = scroll.Content;

    local HeaderLabel = tab:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge");
    HeaderLabel:SetPoint("TOPLEFT", tab, "BOTTOMLEFT", 8, -8);
    HeaderLabel:SetJustifyH("LEFT");
    HeaderLabel:SetText(L["OPTIONS_MAILER_HEADER"]);
    -- table.insert(settingsFrame.MostRecentTab.objects, HeaderLabel);
    settingsFrame.MostRecentTab:AddObject(HeaderLabel);
    HeaderLabel:Show();

    local DescriptionLabel = tab:CreateFontString(nil, "ARTWORK", "GameFontWhiteSmall");
    DescriptionLabel:SetPoint("TOPLEFT", HeaderLabel, "BOTTOMLEFT", 8, -8);
    --DescriptionLabel:SetPoint("RIGHT", tab.parent, "TOPRIGHT", -800, 0);
    DescriptionLabel:SetPoint("RIGHT", scroll, "TOPRIGHT", -32, 0);
    DescriptionLabel:SetJustifyH("LEFT");
    DescriptionLabel:SetText(L["OPTIONS_MAILER_DESCRIPTION"]); -- TODO: Gotta update that damn description at some point
    -- table.insert(settingsFrame.MostRecentTab.objects, DescriptionLabel);
    settingsFrame.MostRecentTab:AddObject(DescriptionLabel);
    DescriptionLabel:Show();

    local EnabledCheckBox = settingsFrame:CreateCheckBox(tab, L["OPTIONS_MAILER_ENABLED_DESCRIPTION"],
function(self) -- OnRefresh
            self:SetChecked(settings:Get("MailerOptions", "Enabled"));
        end,
function(self) -- OnClick
            settings:Set("MailerOptions", "Enabled", self:GetChecked());
        end);
    EnabledCheckBox:SetPoint("TOPLEFT", DescriptionLabel, "BOTTOMLEFT", 0, -8);
    EnabledCheckBox:Show();

    local CharacterLabel = tab:CreateFontString(nil, "ARTWORK", "GameFontWhite");
    CharacterLabel:SetPoint("TOPLEFT", EnabledCheckBox, "BOTTOMLEFT", 0, -8);
    CharacterLabel:SetJustifyH("LEFT");
    CharacterLabel:SetText(L["OPTIONS_MAILER_CHARACTER_DESCRIPTION"]);
    -- table.insert(settingsFrame.MostRecentTab.objects, CharacterLabel);
    settingsFrame.MostRecentTab:AddObject(CharacterLabel);
    CharacterLabel:Show();

    local CharacterEditBox = CreateFrame("EditBox", "Character-EditBox", tab, "InputBoxTemplate");
    CharacterEditBox:SetFontObject("GameFontWhite");
    CharacterEditBox:SetPoint("TOPLEFT", CharacterLabel, "TOPRIGHT", 16, 4);
    CharacterEditBox:SetPoint("RIGHT", scroll, "RIGHT", -32, 0);
    CharacterEditBox:SetHeight(18);
    CharacterEditBox:SetAutoFocus(false);
    CharacterEditBox:SetMultiLine(false);
    CharacterEditBox.OnRefresh = function(self)
        local characterstring = settings:Get("MailerOptions", "Character");

        if characterstring ~= nil and type(characterstring) == "string" then
            self:SetText(characterstring);

            if not CharacterEditBox.Initialized then
                CharacterEditBox:SetCursorPosition(0);
                CharacterEditBox.Initialized = true;
            end
        end
    end;
    CharacterEditBox:SetScript("OnTextChanged", function(self)
        if initialized then
            settings:Set("MailerOptions", "Character", self:GetText());
        end
    end);
    settingsFrame.MostRecentTab:AddObject(CharacterEditBox);
    CharacterEditBox:OnRefresh();
    CharacterEditBox:Show();

    local UseWarbankCheckBox = settingsFrame:CreateCheckBox(tab, L["OPTIONS_MAILER_USEWARBANK_DESCRIPTION"],
            function(self) -- OnRefresh
                self:SetChecked(settings:Get("MailerOptions", "UseWarbank"));
            end,
            function(self) -- OnClick
                settings:Set("MailerOptions", "UseWarbank", self:GetChecked());
            end);
    UseWarbankCheckBox:SetPoint("TOPLEFT", CharacterLabel, "BOTTOMLEFT", 0, -12);
    UseWarbankCheckBox:Show();

    local WarbankTabLabel = tab:CreateFontString(nil, "ARTWORK", "GameFontWhite");
    WarbankTabLabel:SetPoint("TOPLEFT", UseWarbankCheckBox, "BOTTOMLEFT", 0, -8);
    WarbankTabLabel:SetJustifyH("LEFT");
    WarbankTabLabel:SetText(L["OPTIONS_MAILER_WARBANKTAB_DESCRIPTION"]);
    -- table.insert(settingsFrame.MostRecentTab.objects, CharacterLabel);
    settingsFrame.MostRecentTab:AddObject(WarbankTabLabel);
    WarbankTabLabel:Show();

    local WarbankTabEditBox = CreateFrame("EditBox", "WarbankTab-EditBox", tab, "InputBoxTemplate");
    WarbankTabEditBox:SetFontObject("GameFontWhite");
    WarbankTabEditBox:SetPoint("TOPLEFT", WarbankTabLabel, "TOPRIGHT", 16, 4);
    WarbankTabEditBox:SetPoint("RIGHT", scroll, "RIGHT", -32, 0);
    WarbankTabEditBox:SetHeight(18);
    WarbankTabEditBox:SetAutoFocus(false);
    WarbankTabEditBox:SetMultiLine(false);
    WarbankTabEditBox:SetNumeric(true);
    WarbankTabEditBox.OnRefresh = function(self)
        local warbanktab = settings:Get("MailerOptions", "WarbankTab");

        if warbanktab ~= nil and type(warbanktab) == "number" then
            self:SetNumber(warbanktab);

            if not WarbankTabEditBox.Initialized then
                WarbankTabEditBox:SetCursorPosition(0);
                WarbankTabEditBox.Initialized = true;
            end
        end
    end;
    WarbankTabEditBox:SetScript("OnTextChanged", function(self)
        if initialized then
            if self:GetNumber() <= C_Bank.FetchNumPurchasedBankTabs(2) then
                settings:Set("MailerOptions", "WarbankTab", self:GetNumber());
            else
                self:SetNumber(settings:Get("MailerOptions", "WarbankTab"));
            end
        end
    end);
    settingsFrame.MostRecentTab:AddObject(WarbankTabEditBox);
    WarbankTabEditBox:OnRefresh();
    WarbankTabEditBox:Show();

    local ItemLabel = tab:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge");
    ItemLabel:SetPoint("TOPLEFT", WarbankTabLabel, "BOTTOMLEFT", 0, -8);
    ItemLabel:SetJustifyH("LEFT");
    ItemLabel:SetText(L["OPTIONS_MAILER_ITEMS_HEADER"]);
    settingsFrame.MostRecentTab:AddObject(ItemLabel);
    ItemLabel:Show();

    settingsFrame:CreateItemGroupings(tab, ItemLabel, 8, 0, 360, {
        ITEMS_GENERAL,
        ITEMS_PET_CHARMS,
        ITEMS_GENERAL_BS,
        ITEMS_FAMILY_BS,
        ITEMS_DUNGEON_REWARDS
    }, settings.SetMailerItem, settings.GetMailerItem);
end)();
]]
--[[
    Squirt Day Helper tab
]]--
--[[
(function()
    local tab = settingsFrame:CreateTab(L["OPTIONS_SQUIRTDAYHELPER_HEADER"], false);

    local HeaderLabel = tab:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge");
    HeaderLabel:SetPoint("TOPLEFT", tab, "TOPLEFT", 0, -8);
    HeaderLabel:SetJustifyH("LEFT");
    HeaderLabel:SetText(L["OPTIONS_SQUIRTDAYHELPER_HEADER"]);
    settingsFrame.MostRecentTab:AddObject(HeaderLabel);
    HeaderLabel:Show();

    local EnabledCheckBox = settingsFrame:CreateCheckBox(tab, L["OPTIONS_SQUIRTDAYHELPER_ENABLED_DESCRIPTION"],
    function(self) -- OnRefresh
        self:SetChecked(settings:Get("SquirtDayHelper", "Enabled"));
    end,
    function(self) -- OnClick
        settings:Set("SquirtDayHelper", "Enabled", self:GetChecked());
        app.SquirtDayHelper:UpdateDisplays();
    end);
    EnabledCheckBox:SetPoint("TOPLEFT", HeaderLabel, "BOTTOMLEFT", 0, 0);
    EnabledCheckBox:Show();
end)();
]]
