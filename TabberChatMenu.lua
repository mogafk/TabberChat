local commonStore = TCNamespace.commonStore
local hue = TCNamespace.hue
local utils = TChatLib.utils

local function refreshChannels()
    local t = {GetChannelList()}
    -- GetCahnnelList returns struct like {1, General, 2, Trade}
    -- keep order {channelNumber, channelName}

    for _, channel in pairs(hue.data) do
        if channel.type == "channel" then
            hue:SetIsAllowed(channel.name, false)
        end
    end

    for i, name in ipairs(t) do
        if utils.math_mod(i, 2) == 0 then
            hue:Add(name)
            hue:SetPrefix(name, "/"..t[i-1])
            hue:SetIsAllowed(name, true)
            hue:SetType(name, "channel")
        end
    end
end

local function loadDefaultsDB()
    commonStore:Restore()
    hue:Restore()
end


local lintenerFrame = CreateFrame("Frame", nil, UIParent)
lintenerFrame:SetScript("OnEvent", function()
    if event == "PLAYER_ENTERING_WORLD" then
        utils.setTimeout(refreshChannels, 1)

        hue:SetIsAllowed("Party", UnitInParty("player"))
        hue:SetIsAllowed("Guild", IsInGuild())
        hue:SetIsAllowed("Raid", UnitInRaid("player"))
    end

    if event == "CHAT_MSG_CHANNEL_NOTICE" then
        -- cant check arg1 for "YOU_JOINED" or "YOU_LEFT" coz
        -- the name of channel(arg8) depends on localization and some system channel might
        -- contain location name(e.g Stormwind) for "Defence" channel or "General" channel
        -- So i decide refresh WHOLE channels with trasholded timeout

        if arg1 == "YOU_JOINED" or arg1 == "YOU_LEFT" then
            -- refreshChannelsThrottled()
            utils.setThrottledTimeout("refreshChannelsTimer", refreshChannels, 1)
        end
    end

    -- if event == "PLAYER_GUILD_UPDATE" then
        -- emits:
        --      once when you accept invitation
        --      twice when you leave
        --      multiple(>18) when you enter the world
    -- end

    -- if event == "PARTY_MEMBERS_CHANGED" then
        -- emits:
        --      when you accept
        --      when invited
        --      when in your party inveted something else
        --      when you leave party
    -- end

    if event == "CHAT_MSG_WHISPER_INFORM" or event == "CHAT_MSG_WHISPER" then
        -- CHAT_MSG_WHISPER_INFORM - outcoming whisper
        -- CHAT_MSG_WHISPER - incoming whisper
        local targetName = arg2
        hue:addWhisper(targetName)
    end

    if arg1 == "TabberChat" then
        loadDefaultsDB()
    end
end)

lintenerFrame:RegisterEvent("ADDON_LOADED")
lintenerFrame:RegisterEvent("VARIABLES_LOADED")
lintenerFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
lintenerFrame:RegisterEvent("CHAT_MSG_CHANNEL_NOTICE")
lintenerFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
lintenerFrame:RegisterEvent("PARTY_MEMBERS_CHANGED")
lintenerFrame:RegisterEvent("CHAT_MSG_WHISPER")
lintenerFrame:RegisterEvent("CHAT_MSG_WHISPER_INFORM")
lintenerFrame:RegisterEvent("PLAYER_GUILD_UPDATE")


local UI = {}
UI.SettingsOption = {
    name = "SettingsOption",
    defaultSettings = {
        text = "",
        debug = false,
        width = "auto" -- or number
    },
    Create = function(self, parent, settings)
        local instance = {
            settings = utils.objectMerge(self.defaultSettings, settings),
            parent = parent
        }
        setmetatable(instance, {__index = self})

        instance.f = CreateFrame("Frame", nil, parent)

        local fontSize = 12
        instance.text = TChatLib.UI.Text:Create(instance.f, {
            text = instance.settings.text,
            fontSize = fontSize
        })
        instance.text:SetPoint(0, 0)

        if instance.settings.width == "auto" then
            local stringWidth = instance.text:GetWidth()
            instance.f:SetWidth(stringWidth)
        else
            instance.f:SetWidth(instance.settings.width)
        end
        instance.f:SetHeight(fontSize)


        if instance.settings.debug then
            instance.f:SetBackdrop(TChatLib.UI.BackdropSmall)
            instance.f:SetBackdropBorderColor(1, 0, 0, 1)
            instance.f:SetBackdropColor(0,0,0,0.9)
        end

        return instance
    end,
    SetWidth = function(self, width)
        self.f:SetWidth(width)
    end,
    SetPoint = function(self, x, y)
        self.f:SetPoint("TOPLEFT", self.parent, x or 0, y or 0)
    end
}


UI.SettingsOptionDropdown = {
    name = "SettingsOptionDropdown",
    super = UI.SettingsOption,
    defaultSettings = {
        dropdownWidth = "auto",
        width = "auto",
        options = {},
        placeholderText = "Choose",
        value = nil,
        debug = false
    },
    Create = function(self, parent, settings)
        local instance = self.super.Create(self, parent, settings)
        instance.settings = utils.objectMerge(self.defaultSettings, instance.settings, settings)
        setmetatable(instance, {__index = self})

        instance.dropdown = instance:CreateDropdown()

        if instance.settings.width == "auto" then
            local stringWidth = instance.text:GetWidth()
            local dropdownWidth = instance.dropdown:GetWidth()

            instance.f:SetWidth(stringWidth+dropdownWidth)
        end

        return instance
    end,
    CreateDropdown = function(self)
        local dropdown = TChatLib.UI.Dropdown:Create(self.f, {
            options = self.settings.options,
            value = self.settings.value,
            anchor = "RIGHT",
            onSelect = self.settings.onSelect
        })

        return dropdown
    end,
    SetValue = function(self, value)
        self.dropdown:SetValue(value)
    end
}
setmetatable(UI.SettingsOptionDropdown, {__index = UI.SettingsOption})


UI.SettingsOptionCheckbox = {
    name = "SettingsOptionCheckbox",
    super = UI.SettingsOption,
    defaultSettings = {
        checkboxSize = 20,
        checkboxAnchor = "RIGHT",
        width = "auto",
        isChecked = false,
        -- onChecked function(isChecked: boolean)
    },
    Create = function(self, parent, settings)
        local defaultSettings = UI.SettingsOptionCheckbox.defaultSettings
        local instance = UI.SettingsOptionCheckbox.super.Create(self, parent, settings)
        instance.settings = utils.objectMerge(defaultSettings, instance.settings, settings)
        setmetatable(instance, {__index = self})

        instance.checkbox = instance:CreateCheckbox()
        instance.checkbox:SetChecked(instance.settings.isChecked)
        instance.checkbox:SetScript("OnClick", function()
            local isChecked = this:GetChecked() or 0

            instance.settings.onChecked(isChecked)
        end)

        if instance.settings.width == "auto" then
            local stringWidth = instance.text:GetWidth()
            instance.f:SetWidth(stringWidth+instance.settings.checkboxSize)
        end

        return instance
    end,
    CreateCheckbox = function(self)
        local checkbox = CreateFrame("CheckButton", nil, self.f, "UICheckButtonTemplate")

        checkbox:SetNormalTexture("")
        checkbox:SetPushedTexture("")
        checkbox:SetHighlightTexture("")

        checkbox:SetBackdrop(TChatLib.UI.Backdrop)
        checkbox:SetBackdropBorderColor(0.72, 0.85, 0.33)
        checkbox:SetBackdropColor(0,0,0,0.95)

        checkbox:SetWidth(self.settings.checkboxSize)
        checkbox:SetHeight(self.settings.checkboxSize)
        checkbox:SetPoint(self.settings.checkboxAnchor, 0, 0)

        return checkbox
    end,
    SetValue = function(self, value)
        self.checkbox:SetChecked(value)
    end,
    GetWidth = function(self)
        local textLength = self.text:GetWidth()

        return self.settings.checkboxSize + textLength
    end
}
setmetatable(UI.SettingsOptionCheckbox, {__index = UI.SettingsOption})


UI.SettingsOptionInput = {
    name = "SettingsOptionInput",
    super = UI.SettingsOption,
    defaultSettings = {
        width = "auto",
        inputWidth = 36,
        type = "string", -- string | number
        value = "",
        -- onChange function(value: string)
    },
    Create = function(self, parent, settings)
        local instance = UI.SettingsOptionInput.super.Create(self, parent, settings)
        instance.settings = utils.objectMerge(self.defaultSettings, instance.settings, settings)
        setmetatable(instance, {__index = self})

        instance.input = instance:CreateInput()
        instance.input:SetPoint("RIGHT", -instance.settings.inputWidth, 0)

        return instance
    end,
    CreateInput = function(self)
        local holder = CreateFrame("Frame", nil, self.f)
        local input = CreateFrame("EditBox", nil, holder)
        local parent = self.f

        input:SetTextColor(.2,1,.8,1)
        input:SetJustifyH("LEFT")
        input:SetTextInsets(5,5,5,5)
        input:SetAutoFocus(false)


        input:SetFontObject(GameFontNormal)

        if self.settings.type == "number" then
            input:SetNumeric(true)
            input:SetAltArrowKeyMode(true)

            parent:SetScript("OnKeyDown", function()
                local step = 1
                if IsShiftKeyDown() then step = 10 end
                if IsControlKeyDown() then step = 5 end

                local val = tonumber(input:GetText()) or 0
                local key = arg1

                if key == "UP" or key == "RIGHT" then
                    input:SetText(tostring(val+step))
                end
                if key == "DOWN" or key == "LEFT" then
                    input:SetText(tostring(val-step))
                end
            end)
        end

        input:SetScript("OnEditFocusGained", function()
            if self.settings.type == "number" then
                input:EnableKeyboard(true)
                parent:EnableKeyboard(true)
            end
            if self.settings.onFocus then
                self.settings.onFocus()
            end
        end)
        input:SetScript("OnEditFocusLost", function()
            if self.settings.type == "number" then
                input:EnableKeyboard(false)
                parent:EnableKeyboard(false)
            end

            if self.settings.onBlur then
                self.settings.onBlur()
            end
        end)

        input:SetScript("OnEscapePressed", function()
            this:ClearFocus()
        end)

        input:SetScript("OnTextChanged", function()
            local value = this:GetText()

            if self.settings.type == "number" and value == "" then
                value = "0"
            end

            self.settings.onChange(value)
        end)

        input:SetBackdrop(TChatLib.UI.BackdropSmall)
        input:SetBackdropBorderColor(0.72, 0.85, 0.33)
        input:SetBackdropColor(0,0,0,0.95)

        holder:SetHeight(18)
        holder:SetWidth(100)
        -- WTF: magick margin 36 :*(
        holder:SetPoint("RIGHT", 36, 0)
        input:SetAllPoints(holder)

        input:SetText(self.settings.value)

        return input
    end,
    SetValue = function(self, value)
        self.input:SetText(value)
    end
}
setmetatable(UI.SettingsOptionInput, {__index = UI.SettingsOption})

UI.SettingsOptionOrdered = {
    name = "SettingsOptionOrdered",
    super = UI.SettingsOptionCheckbox,
    defaultSettings = {
        width = "auto",
        buttonSize = 20,
        -- onOrderChange
    },
    Create = function(self, parent, settings)
        settings.checkboxAnchor = "LEFT"

        local instance = UI.SettingsOptionOrdered.super.Create(self, parent, settings)
        instance.settings = utils.objectMerge(self.defaultSettings, instance.settings, settings)
        setmetatable(instance, {__index = self})

        instance.text:SetPoint(20, 0)

        local buttonTop = instance:CreateButton(true)
        local buttonBottom = instance:CreateButton(false)
        buttonTop:SetPoint("RIGHT", -20, 0)

        buttonTop:SetScript("OnClick", function()
            instance.settings.onOrderChange('above')
        end)
        buttonBottom:SetScript("OnClick", function()
            instance.settings.onOrderChange('below')
        end)
        instance:Render()

        return instance
    end,
    CreateButton = function(self, rotate180)
        local btn = CreateFrame("Button", nil, self.f, "UIPanelButtonTemplate")

        btn:SetHeight(self.settings.buttonSize)
        btn:SetWidth(self.settings.buttonSize)
        btn:SetPoint("RIGHT", 0, 0)

        btn:SetText("")

        local texPath = "Interface\\AddOns\\TabberChat\\arrowdown16"

        btn:SetNormalTexture(texPath)

        local normal = btn:GetNormalTexture()

        normal:ClearAllPoints()
        normal:SetHeight(16)
        normal:SetWidth(16)
        normal:SetTexCoord(0, 1, 0, 1)
        normal:SetPoint("TOPLEFT", btn, "TOPLEFT", 6, -6)
        normal:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -6, 6)
        normal:SetVertexColor(0.72, 0.85, 0.33, 1)

        if rotate180 then
            normal:SetTexCoord(1, 0, 1, 0)
        end

        local hl = btn:CreateTexture(nil, "HIGHLIGHT")
        hl:SetHeight(16)
        hl:SetWidth(16)
        hl:ClearAllPoints()
        hl:SetAllPoints()
        hl:SetTexture("Interface\\Buttons\\WHITE8x8")
        hl:SetVertexColor(0.72, 0.85, 0.33, 0.25)
        btn:SetHighlightTexture(hl)
        btn:SetPushedTexture(nil)

        local er, eg, eb, ea = .4,.4,.4,1
        local br, bg, bb, ba = 0,0,0,1


        btn:SetBackdrop(TChatLib.UI.Backdrop)
        btn:SetBackdropColor(br, bg, bb, ba)
        btn:SetBackdropBorderColor(er, eg, eb , ea)

        return btn
    end,
    GetMinWidth = function(self)
        local textLength = self.text:GetWidth()

        return textLength + self.settings.checkboxSize + self.settings.buttonSize*2
    end,
    Render = function(self)
        if self.settings.width == "auto" then
            self.f:SetWidth(self:GetMinWidth())
        end

    end
}
setmetatable(UI.SettingsOptionOrdered, {__index = UI.SettingsOptionCheckbox})

UI.SettingsBlock = {
    name = "SettingsBlock",
    defaultSettings = {
        headerColor = "ACCENT_COLOR",
        headerFont = TChatLib.UI.TEXT_FONT,
        headerText = "",
        contentPaddingLeft = 12,
        contentPaddingTop = 24,
        debug = false
    },
    Create = function(self, parent, settings)
        local defaultSettings = UI.SettingsBlock.defaultSettings
        local instance = {
            settings = utils.objectMerge(defaultSettings, settings),
            parent = parent
        }
        setmetatable(instance, {__index = self})

        instance.f = CreateFrame("Frame", nil, parent)
        instance.header = TChatLib.UI.Text:Create(instance.f, {
            text = utils.colorTextHex(instance.settings.headerText, TChatLib.UI.ACCENT_COLOR.hex),
            fontSize = 14
        })

        instance.f:SetWidth(4)
        instance.f:SetHeight(4)

        if instance.settings.debug then
            instance.f:SetBackdrop(TChatLib.UI.BackdropSmall)
            instance.f:SetBackdropBorderColor(1, 0, 0, 1)
            instance.f:SetBackdropColor(0,0,0,0.9)
        end

        instance.contentF = CreateFrame("Frame", nil, instance.f)
        instance.contentF:SetWidth(4)
        instance.contentF:SetHeight(4)
        instance.contentF:SetPoint(
            "TOPLEFT",
            instance.f,
            instance.settings.contentPaddingLeft,
            -instance.settings.contentPaddingTop
        )

        return instance
    end,
    SetPoint = function(self, parent, x, y)
        self.f:SetPoint("TOPLEFT", parent, x or 0, y or 0)
    end
}

UI.SettingsBlockPosition = {
    name = "SettingsBlockPosition",
    super = UI.SettingsBlock,
    defaultSettings = {
        minWidth = 240
    },
    Create = function(self, parent, settings)
        local instance = self.super.Create(self, parent, settings)
        instance.settings = utils.objectMerge(self.defaultSettings, instance.settings, settings)
        setmetatable(instance, {__index = self})

        local chatPlaceholder = nil
        local options = {}
        local showHint = UI.SettingsOptionCheckbox:Create(instance.contentF, {
            isChecked = commonStore:Get("showTabHelper"),
            onChecked = function(isChecked)
                commonStore:Set("showTabHelper", isChecked)
            end,
            text = "Show tab helper",
            width = instance.settings.minWidth,
        })
        table.insert(options, {option = showHint, storeKey = "showTabHelper"})

        local hintPosition = UI.SettingsOptionDropdown:Create(instance.contentF, {
            options = {
                {text = "TOPLEFT", value = "TOPLEFT"},
                {text = "TOPRIGHT", value = "TOPRIGHT"},
                {text = "BOTTOMLEFT", value = "BOTTOMLEFT"},
                {text = "BOTTOMRIGHT", value = "BOTTOMRIGHT"},
            },
            value = commonStore:Get("helperPosition"),
            text = "Helper position",
            width = instance.settings.minWidth,
            onSelect = function(value)
                commonStore:Set("helperPosition", value)
            end
        })
        table.insert(options, {option = hintPosition, storeKey = "helperPosition"})

        local changePosition = UI.SettingsOptionCheckbox:Create(instance.contentF, {
            isChecked = commonStore:Get("enableChatReposition"),
            onChecked = function(isChecked)
                commonStore:Set("enableChatReposition", isChecked)
            end,
            text = "Enable reposition",
            width = instance.settings.minWidth
        })
        table.insert(options, {option = changePosition, storeKey = "enableChatReposition"})

        local positionX = UI.SettingsOptionInput:Create(instance.contentF, {
            text = "Position X",
            width = instance.settings.minWidth,
            type = "number",
            value = commonStore:Get("chatPositionX"),
            onChange = function(value)
                commonStore:Set("chatPositionX", value)
                chatPlaceholder:SetPointX(value)
            end,
            onFocus = function()
                chatPlaceholder:Show()
            end,
            onBlur = function()
                chatPlaceholder:Hide()
            end,
        })
        table.insert(options, {option = positionX, storeKey = "chatPositionX"})

        local positionY = UI.SettingsOptionInput:Create(instance.contentF, {
            text = "Position Y",
            width = instance.settings.minWidth,
            type = "number",
            value = commonStore:Get("chatPositionY"),
            onChange = function(value)
                commonStore:Set("chatPositionY", value)
                chatPlaceholder:SetPointY(value)
            end,
            onFocus = function()
                chatPlaceholder:Show()
            end,
            onBlur = function()
                chatPlaceholder:Hide()
            end,
        })
        table.insert(options, {option = positionY, storeKey = "chatPositionY"})

        chatPlaceholder = TChatLib.UI.FramePlaceholder:Create({
            width = commonStore:Get("chatWidth"),
            height = 32,
            text = "ChatFrameEditBox placeholder",
            onDragStop = function(x, y)
                positionX:SetValue(x)
                positionY:SetValue(y)
            end
        })

        local isChatWidthChanged = UI.SettingsOptionCheckbox:Create(instance.contentF, {
            isChecked = commonStore:Get("enableCustomWidth"),
            onChecked = function(isChecked)
                commonStore:Set("enableCustomWidth", isChecked)
            end,
            text = "Enable custom width",
            width = instance.settings.minWidth
        })
        table.insert(options, {option = isChatWidthChanged, storeKey = "enableCustomWidth"})

        local chatWidth = UI.SettingsOptionInput:Create(instance.contentF, {
            text = "Chat width",
            width = instance.settings.minWidth,
            type = "number",
            value = commonStore:Get("chatWidth"),
            onChange = function(value)
                commonStore:Set("chatWidth", value)
                chatPlaceholder:SetWidth(value)
            end,
            onFocus = function()
                chatPlaceholder:Show()
            end,
            onBlur = function()
                chatPlaceholder:Hide()
            end,
        })
        table.insert(options, {option = chatWidth, storeKey = "chatWidth"})

        local isModernDesign = UI.SettingsOptionCheckbox:Create(instance.contentF, {
            isChecked = commonStore:Get("enableModernChatDesign"),
            onChecked = function(isChecked)
                commonStore:Set("enableModernChatDesign", isChecked)
            end,
            text = "Enable modern design",
            width = instance.settings.minWidth
        })
        table.insert(options, {option = isModernDesign, storeKey = "enableModernChatDesign"})

        local showChatFrameControls = UI.SettingsOptionCheckbox:Create(instance.contentF, {
            isChecked = commonStore:Get("enableChatFrameControls"),
            onChecked = function(isChecked)
                commonStore:Set("enableChatFrameControls", isChecked)
            end,
            text = "Enable chatframe controls",
            width = instance.settings.minWidth
        })
        table.insert(options, {option = showChatFrameControls, storeKey = "enableChatFrameControls"})

        instance.options = options

        instance:Render()

        return instance
    end,
    Render = function(self)
        local verticalCursor = 0
        local verticalGap = 24

        for _, item in ipairs(self.options) do
            local value = commonStore:Get(item.storeKey)

            item.option:SetValue(value)
            item.option:SetPoint(0, verticalCursor)
            verticalCursor = verticalCursor - verticalGap
        end
    end,
    GetWidth = function(self)
        -- TOOD: should be dynamic
        return self.settings.minWidth + self.settings.contentPaddingLeft
    end
}
setmetatable(UI.SettingsBlockPosition, {__index = UI.SettingsBlock})

UI.SettingsBlockChannelsOrder = {
    name = "SettingsBlockChannelsOrder",
    super = UI.SettingsBlock,
    defaultSettings = {},
    Create = function(self, parent, settings)
        local instance = self.super.Create(self, parent, settings)
        instance.minWidth = 0
        setmetatable(instance, {__index = self})
        instance.settings = utils.objectMerge(self.defaultSettings, instance.settings, settings)
        instance.options = {}

        instance:Render()

        return instance
    end,
    _CreateOrderChangeHandler = function(self, option)
        local that = self
        return function(direction)
            hue:MoveWeight(option, direction)

            that:Render()
        end
    end,
    _CreateOrderCheckboxHandler = function(option)
        return function(isChecked)
            hue:SetShow(option.name, isChecked)
        end
    end,
    Render = function(self)
        local channels = hue:GetWeightedList()

        for _, value in ipairs(channels) do
            local cacheKey = value.name
            local cachedOption = self.options[cacheKey]
            if not cachedOption then
                local line = UI.SettingsOptionOrdered:Create(self.contentF, {
                    text = value.name,
                    isChecked = value.show,
                    onOrderChange = self:_CreateOrderChangeHandler(value),
                    onChecked = self:_CreateOrderCheckboxHandler(value),
                })

                self.minWidth = max(self.minWidth, line:GetMinWidth())

                self.options[cacheKey] = line
            end
        end

        for _, option in pairs(self.options) do
            option.f:Hide()
        end

        local optionsGap = 24
        local verticalCursor = 0
        for _, value in  ipairs(channels) do
            local cacheKey = value.name
            local cachedOption = self.options[cacheKey]

            cachedOption.f:Show()

            cachedOption:SetPoint(0, verticalCursor)
            verticalCursor = verticalCursor - optionsGap

            cachedOption.checkbox:SetChecked(value.show)
            cachedOption:SetWidth(self.minWidth)
        end

    end,
    GetHeight = function(self)
        local optionsLength = table.getn(utils.tableValues(self.options))

        return self.settings.contentPaddingTop + 24*(optionsLength+1)
    end,
    GetWidth = function(self)
        return self.minWidth + self.settings.contentPaddingLeft
    end
}
setmetatable(UI.SettingsBlockChannelsOrder, {__index = UI.SettingsBlock})


UI.Settings = {
    name = "Settings",
    defaultSettings = {
        padding = {12, 20, 12, 20},
    },
    Create = function(self, settings)
        local instance = {
            settings = utils.objectMerge(self.defaultSettings, settings)
        }
        setmetatable(instance, {__index = self})

        instance.f = instance:CreateFrame()
        instance.close = instance:CreateCloseBtn()
        instance.header = instance:CreateHeader()
        instance.save = instance:CreateSaveBtn()

        instance.positionBlock = UI.SettingsBlockPosition:Create(instance.f, {
            headerText = "ChatFrame settings"
        })
        instance.channelsBlock = UI.SettingsBlockChannelsOrder:Create(instance.f, {
            headerText = "Order for tab",
        })

        return instance
    end,
    CreateFrame = function()
        local borderColor = TChatLib.UI.ACCENT_COLOR.rgb

        local f = CreateFrame("Frame", nil, UIParent)
        f:SetBackdrop(TChatLib.UI.Backdrop)
        f:SetBackdropBorderColor(borderColor.r, borderColor.g, borderColor.b)
        f:SetBackdropColor(0,0,0,0.95)
        f:SetPoint("CENTER",0,0)

        f:EnableMouse(true)
        f:SetMovable(true)
        f:RegisterForDrag("LeftButton")

        f:SetScript("OnDragStart", function()
            f:StartMoving()
        end)
        f:SetScript("OnDragStop", function()
            f:StopMovingOrSizing()
        end)


        f:SetHeight(300)
        f:SetWidth(500)

        return f
    end,
    CreateCloseBtn = function(self)
        local close = CreateFrame("Button", nil, self.f, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", 0, 0)

        return close
    end,
    CreateHeader = function(self)
        local color =  TChatLib.UI.ACCENT_COLOR.hex
        local header = TChatLib.UI.Text:Create(self.f, {
            text = utils.colorTextHex('Tabber', color).."Chat settings",
            fontSize = 16,
            anchor = "TOP"
        })
        header:SetPoint(0, -12)
    end,
    CreateSaveBtn = function(self)
        local btn = TChatLib.UI.Button:Create(self.f, {
            text = "Save & Close",
            minWidth = 160,
            anchor = "BOTTOMRIGHT",
            onClick = function()
                hue:Persist()
                commonStore:Persist()

                ReloadUI()
            end
        })
        btn:SetPoint(-self.settings.padding[2], self.settings.padding[3])

        return btn
    end,
    Render = function(self)
        local buttonTopMargin = 4
        local horizonalGap = 40
        self.positionBlock:Render()
        self.channelsBlock:Render()

        self.positionBlock:SetPoint(self.f, self.settings.padding[4], -40)
        local channelsLeft = self.settings.padding[4] + self.positionBlock:GetWidth() + horizonalGap
        self.channelsBlock:SetPoint(self.f, channelsLeft, -40)

        local height = self.settings.padding[1] + self.settings.padding[3] + self.channelsBlock:GetHeight() + self.save:GetHeight() + buttonTopMargin
        self.f:SetHeight(max(300, height))
        self.f:SetWidth(self.settings.padding[2] + self.settings.padding[4] + self.positionBlock:GetWidth() + self.channelsBlock:GetWidth() + horizonalGap)
    end,
    Show = function(self)
        self.f:Show()
    end,
    Hide = function(self)
        self.f:Hide()
    end
}


local settingsModal = UI.Settings:Create(UIParent, {})
settingsModal.f:SetPoint("TOPLEFT", UIParent, 300, -40)
settingsModal:Hide()


SLASH_TABBERCHAT1 = "/tabberchat"
SLASH_TABBERCHAT2 = "/tc"
SlashCmdList["TABBERCHAT"] = function()
    if settingsModal.f:IsShown() then
        settingsModal:Hide()
    else
        commonStore:Restore()
        hue:Restore()

        settingsModal:Render()
        settingsModal:Show()
    end
end
