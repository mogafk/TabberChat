std = "lua51"
codes = true
globals = {
    -- these globals can be set and accessed.
    -- built-in globals
    "max",
    "date",
    "time",
    "this",
    "ChatTypeInfo",
    "GetChannelName",
    "GetChannelList",
    "GetChatWindowInfo",
    "CreateFrame",
    "UIParent",
    "ChatFrameEditBox",
    "GameFontWhite",
    "GameFontNormal",
    "getglobal",
    "IsShiftKeyDown",
    "IsControlKeyDown",
    "ChatEdit_UpdateHeader",
    "ChatEdit_OnEnterPressed",
    "ChatEdit_OnEscapePressed",
    "ChatEdit_SendText",
    "event",
    "UnitInParty",
    "IsInGuild",
    "UnitInRaid",
    "arg1",
    "arg2",
    "SlashCmdList",
    "SLASH_TABBERCHAT1",
    "SLASH_TABBERCHAT2",
    "ReloadUI",
    "STANDARD_TEXT_FONT",
    "UIDropDownMenu_Initialize",
    "UIDropDownMenu_SetText",
    "UIDropDownMenu_SetWidth",
    "UIDropDownMenu_CreateInfo",
    "UIDropDownMenu_AddButton",

    -- my variables
    "TabberChatDB",
    "TChatLib",
    "TCNamespace",
}

read_globals = {
    -- these globals can only be accessed.
    table = {fields = { getn = {} }},
    math = {fields = {mod = {}}}
}