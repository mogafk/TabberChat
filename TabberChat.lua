local utils = TChatLib.utils
local commonStore = TCNamespace.commonStore
local hue = TCNamespace.hue

local function getColorByChannel(channel)
    if channel.type == 'predefined' or channel.type == 'whisper' then
        local mapChats = {
            Say = "SAY",
            Party = "PARTY",
            Guild = "GUILD",
            Raid = "RAID",
            Whisper = "WHISPER"
        }

        return ChatTypeInfo[mapChats[channel.name]]
    end
    if channel.type == 'channel' then
        local channelNumber = GetChannelName(channel.name)
        local defaultChannelColor = ChatTypeInfo["CHANNEL"]
        local color = ChatTypeInfo["CHANNEL"..channelNumber]

        -- If color of channel hasnt been changed use default
        return color or defaultChannelColor
    end
end

local function createOnShowChateFrame(parentName)
    return function()
        local buttons = {
            getglobal(parentName.."BottomButton"),
            getglobal(parentName.."DownButton"),
            getglobal(parentName.."UpButton"),
            getglobal("ChatFrameMenuButton")
        }

        for _, frame in ipairs(buttons) do
            if frame then
                frame:Hide()
            end
        end
    end
end

local ChatFrameHeader = {
    aliases = {
        LookingForGroup = "LFG",
        LocalDefense = "Defense"
    },
    Create = function(self)
        local instance = {}
        setmetatable(instance, {__index = self})

        local f = CreateFrame("Frame", nil, UIParent)
        f:SetFrameStrata("TOOLTIP")

        f:SetHeight(30)
        f:SetWidth(60)

        local title = TChatLib.UI.Text:Create(f, {
            text = "/say",
            anchor = "LEFT"
        })
        title:SetPoint(12, 2)
        title.text:ClearAllPoints()
        title.text:SetPoint("LEFT", title.parent, "LEFT", 12, 0)
        title.text:SetPoint("RIGHT", title.parent, "RIGHT", 0, 0)


		f:SetBackdrop(TChatLib.UI.BackdropSmall)
		f:SetBackdropColor(0, 0, 0, 1)
		f:SetBackdropBorderColor(0.4, 0.4, 0.4, 0)

        instance.f = f
        instance.title = title

        return instance
    end,
    Reposition = function(self)
        local leftPos = ChatFrameEditBox:GetLeft()
        local bottomPos = ChatFrameEditBox:GetBottom()

        self.f:SetPoint("BOTTOMLEFT", leftPos, bottomPos+1)
    end,
    SetCursor = function(self, cursor)
        local channelsList = hue:GetChats()
        local channel = channelsList[cursor + 1]
        local color = getColorByChannel(channel)

        self.f:SetBackdropColor(color.r, color.g, color.b, 0.3)
        if channel.type == 'whisper' then
            self.title.text:SetText(channel.targetName)
        else
            self.title.text:SetText(self.aliases[channel.name] or channel.name)
        end

        local textWidth = self.title:GetWidth()
        local minWidth = textWidth + 12 + 12
        if minWidth > 100 then
            self.f:SetWidth(100)
            ChatFrameEditBox:SetTextInsets(100 + 6, 0, 0, 0)
        else
            self.f:SetWidth(minWidth)
            ChatFrameEditBox:SetTextInsets(minWidth + 6, 0, 0, 0)
        end
    end,
    Show = function(self)
        self.f:Show()
    end,
    Hide = function(self)
        self.f:Hide()
    end
}
local ChatFrameHint = {
    Create = function(self)
        local instance = {}
        setmetatable(instance, {__index = self})

        local f = CreateFrame("Frame", nil, UIParent)
        f:SetHeight(30)
        f:SetWidth(300)

        local title = f:CreateFontString("Status", "LOW", "GameFontNormal")
        title:SetFontObject(GameFontWhite)
        title:SetPoint("TOPLEFT", f, 0, 0)
        title:SetFont(TChatLib.UI.TEXT_FONT, 12)

        f:SetPoint("BOTTOMLEFT", 0, 0)
        f:Hide()

        instance.f = f
        instance.title = title

        return instance
    end,
    Show = function(self)
        self.f:Show()
    end,
    Hide = function(self)
        self.f:Hide()
    end,
    Reposition = function(self, hintPosition)
        local leftPos = ChatFrameEditBox:GetLeft()
        local bottomPos = ChatFrameEditBox:GetBottom() - ChatFrameEditBox:GetHeight()

        if string.find(hintPosition, 'TOP') then
            bottomPos  = ChatFrameEditBox:GetBottom() + ChatFrameEditBox:GetHeight()/2
        end

        if string.find(hintPosition, "RIGHT") then
            leftPos = ChatFrameEditBox:GetRight() - self.title:GetStringWidth()
        end

        self.f:SetPoint("BOTTOMLEFT", leftPos, bottomPos)
    end,
    SetCursor = function(self, cursor)
        local channelsList = hue:GetChats()

        local hintString = ""
        local prevCursor = utils.math_mod(cursor, table.getn(channelsList))
        prevCursor = prevCursor > 0 and prevCursor or table.getn(channelsList)

        local prevColor = getColorByChannel(channelsList[prevCursor])
        hintString = hintString .. utils.colorText(channelsList[prevCursor].name, prevColor)
        hintString = hintString .. " << Shift+Tab | Tab >> "

        local nextCursor = utils.math_mod(cursor + 1, table.getn(channelsList)) + 1
        local nextColor = getColorByChannel(channelsList[nextCursor])
        hintString = hintString .. utils.colorText(channelsList[nextCursor].name, nextColor)

        self.title:SetText(hintString)
    end
}


local chatFrameHeader = ChatFrameHeader:Create()
local chatFrameHint = ChatFrameHint:Create()

local tsCursorUsed = 0
local cursor = 0

chatFrameHint:Hide()
chatFrameHeader:Hide()

commonStore:onRestore(function()

    local SHOW_HINT = commonStore:Get("showTabHelper")
    local HINT_POSITION = commonStore:Get("helperPosition")
    local ENABLE_REPOSITION = commonStore:Get("enableChatReposition")
    local CHAT_X = commonStore:Get("chatPositionX")
    local CHAT_Y = commonStore:Get("chatPositionY")
    local ENABLE_CUSTOM_WIDTH = commonStore:Get("enableCustomWidth")
    local CHAT_WIDTH = commonStore:Get("chatWidth")
    local ENABLE_MODERN_DESIGN = commonStore:Get("enableModernChatDesign")
    local ENABLE_OLD_FRAME_CONTROLS = commonStore:Get("enableChatFrameControls")

    if utils.tobool(SHOW_HINT) then
        ChatFrameEditBox:SetScript("OnShow", function()
            local dTime = utils.getTimestamp() - tsCursorUsed
            if dTime > TCNamespace.CHAT_UNSTICK then
                cursor = 0
                tsCursorUsed = 0
            end

            local channelsList = hue:GetChats()
            local channel = channelsList[cursor + 1]
            ChatFrameEditBox:Insert(channel.prefix.." ")

            chatFrameHint:Reposition(HINT_POSITION)
            chatFrameHint:Show()
            if utils.tobool(ENABLE_MODERN_DESIGN) then
                chatFrameHeader:Show()
                chatFrameHeader:Reposition()
            end
        end)

        ChatFrameEditBox:SetScript("OnHide", function()
            chatFrameHint:Hide()

            if utils.tobool(ENABLE_MODERN_DESIGN) then
                chatFrameHeader:Hide()
            end
        end)
    end

    if utils.tobool(ENABLE_REPOSITION) then
        ChatFrameEditBox:ClearAllPoints()
        local chatWidth = 200
        if utils.tobool(ENABLE_CUSTOM_WIDTH) then
            chatWidth = CHAT_WIDTH
        end

        local chatHeight = ChatFrameEditBox:GetHeight()

        ChatFrameEditBox:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", CHAT_X, CHAT_Y - chatHeight)
        ChatFrameEditBox:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", CHAT_X + chatWidth, CHAT_Y - chatHeight)
    end

    if utils.tobool(ENABLE_MODERN_DESIGN) then
        local chatRegions = {ChatFrameEditBox:GetRegions()}

        for _, region in ipairs(chatRegions) do
            local regionType = region:GetObjectType()
            if regionType == "Texture" then
                region:Hide()
            end
        end

        ChatFrameEditBox:SetBackdrop(TChatLib.UI.BackdropSmall)
        ChatFrameEditBox:SetBackdropBorderColor(0.72, 0.85, 0.33, 0.5)
        ChatFrameEditBox:SetBackdropColor(0,0,0,0.65)
    end

    if not utils.tobool(ENABLE_OLD_FRAME_CONTROLS) then
        local parents = {
            "ChatFrame1",
            "ChatFrame2",
            "ChatFrame3",
            "ChatFrame4",
            "ChatFrame5",
            "ChatFrame6",
            "ChatFrame7"
        }

        for _, parentName in ipairs(parents) do
            local parentFrame = getglobal(parentName)

            if parentFrame then
                local onShowHandler = createOnShowChateFrame(parentName)
                utils.hookScript(parentFrame, "OnShow", onShowHandler)
                onShowHandler()
            end
        end
    end
end)

ChatFrameEditBox:SetScript("OnTabPressed", function()
    local channelsList = hue:GetChats()

    if IsShiftKeyDown() then
        cursor = utils.math_mod(cursor - 1, table.getn(channelsList))
        -- if it's negative or 0 set last item of channelsList:
        cursor = cursor >= 0 and cursor or table.getn(channelsList) - 1
    else
        cursor = utils.math_mod(cursor + 1, table.getn(channelsList))
    end

    local channel = channelsList[cursor + 1]
    ChatFrameEditBox:SetText(channel.prefix.." "..ChatFrameEditBox:GetText())
end)

-- Monkey patching default chad edit behavior below:
ChatTypeInfo["SAY"].sticky = 0
ChatTypeInfo["PARTY"].sticky = 0
ChatTypeInfo["RAID"].sticky = 0
ChatTypeInfo["GUILD"].sticky = 0
ChatTypeInfo["OFFICER"].sticky = 0
ChatTypeInfo["CHANNEL"].sticky = 0
ChatTypeInfo["WHISPER"].sticky = 0
ChatTypeInfo["RAID_WARNING"].sticky = 0
ChatTypeInfo["BATTLEGROUND"].sticky = 0
ChatTypeInfo["HARDCORE"].sticky = 0

local mapChatType = {
    SAY = "Say",
    PARTY = "Party",
    RAID = "Raid",
    GUILD = "Guild"
}

local function getCommonChannelName(channelNumber)
    local channels = {GetChannelList()}

    for i, item in ipairs(channels) do
        if utils.math_mod(i, 2) == 1 and item == channelNumber then
            return channels[i+1]
        end
    end

    return nil
end

function ChatEdit_UpdateHeader(editBox)
	local type = editBox.chatType;
    if ( not type ) then
		return;
	end
    local info = ChatTypeInfo[editBox.chatType]
    local channelsList = hue:GetChats()

	if (type == "WHISPER") then
        local targetName = string.lower(editBox.tellTarget)
        hue:addWhisper(targetName)

        channelsList = hue:GetChats()
        for index, value in ipairs(channelsList) do
            if value.targetName == targetName  then
                cursor = index - 1
            end
        end
    else
        local findString = mapChatType[type]
        if (type == "CHANNEL") then
            findString = getCommonChannelName(editBox.channelTarget)
        end

        for index, value in ipairs(channelsList) do
            if value.name == findString then
                cursor = index - 1
            end
        end
    end

    chatFrameHint:SetCursor(cursor)

    local ENABLE_MODERN_DESIGN = commonStore:Get("enableModernChatDesign")
    if utils.tobool(ENABLE_MODERN_DESIGN) then
        local channel = channelsList[cursor + 1]
        local color = getColorByChannel(channel)

        ChatFrameEditBox:SetBackdropBorderColor(color.r, color.g, color.b, 0.5)
    end

    -- work with header:
    if utils.tobool(ENABLE_MODERN_DESIGN) then
        chatFrameHeader:SetCursor(cursor)
    else
        local header = getglobal(editBox:GetName().."Header");
        if not header then
            return;
        end

        local channel = channelsList[cursor + 1]
        local color = getColorByChannel(channel)

        header:SetTextColor(color.r, color.g, color.b)
        header:SetText(channel.name..":")
        if channel.type == 'whisper' then
            header:SetText("To "..channel.targetName..":")
        end

        editBox:SetTextInsets(15 + header:GetWidth(), 13, 0, 0);
        editBox:SetTextColor(info.r, info.g, info.b);
    end
end

function ChatEdit_OnEnterPressed()
    local text = this:GetText();
    if text ~= "" then
        tsCursorUsed = utils.getTimestamp()
    end

	ChatEdit_SendText(this, 1);

	ChatEdit_OnEscapePressed(this);
end
