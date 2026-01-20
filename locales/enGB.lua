

if GetLocale() ~= "enGB" then
    return;
end

local _, app = ...;
local L = app.L;

for key, value in pairs({
    -- ["TITLE"] = "|cff36465dGratzie Witch|r";
})
do L[key] = value; end
