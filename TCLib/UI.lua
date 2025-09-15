local utils = TChatLib.utils

TChatLib.UI.ACCENT_COLOR = {
    hex = "BADA55",
    rgb = {r = 0.72, g = 0.85, b = 0.33}
}
TChatLib.UI.TEXT_FONT = STANDARD_TEXT_FONT or "Fonts\\ARIALN.TTF"

TChatLib.UI.Backdrop = {
	bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
	edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true,
	tileSize = 32,
	edgeSize = 16,
	insets = { left = 5, right = 5, top = 5, bottom = 5 },
}
TChatLib.UI.BackdropSmall = {
    bgFile = "Interface\\BUTTONS\\WHITE8X8", tile = false, tileSize = 0,
    edgeFile = "Interface\\BUTTONS\\WHITE8X8", edgeSize = 1,
    insets = {left = 0, right = 0, top = 0, bottom = 0},
}

TChatLib.UI.Text = {
    name = "Text",
    defaultSettings = {
        fontSize = 12,
        justify = "LEFT",
        inherits = GameFontWhite,
        anchor = "TOPLEFT",
        text = "",
        flag = "OUTLINE"
    },
    Create = function(self, parent, settings)
        local instance = {
            settings = utils.objectMerge(self.defaultSettings, settings),
            parent = parent
        }
        setmetatable(instance, {__index = self})
        instance.text = instance:CreateFont()

        return instance
    end,
    CreateFont = function(self)
        local text = self.parent:CreateFontString("Status", "LOW", self.settings.inherits)

        text:SetFontObject(self.settings.inherits)
        text:SetJustifyH(self.settings.justify)
        text:SetFont(TChatLib.UI.TEXT_FONT, self.settings.fontSize, self.settings.flag)
        text:SetText(self.settings.text)

        text:SetPoint(self.settings.anchor, self.parent, 0, 0)

        return text
    end,
    GetWidth = function(self)
        -- FIX: If user changed GetCVar("uiScale") in "video setting",
        -- width of string become smaller than actual text width
        return self.text:GetStringWidth()
    end,
    SetPoint = function(self, x, y)
        self.text:SetPoint(self.settings.anchor, self.parent, x or 0, y or 0)
    end
}

TChatLib.UI.Dropdown = {
    name = "Dropdown",
    defaultSettings = {
        width = 100,
        height = 24,
        options = {},
        -- options like:
            -- {
            -- {text = "first option", value = "first_value"},
            -- {text = "second option", value = "second_value"},
            -- }
        placeholderText = "Choose",
        anchor = "LEFT",
        -- onSelect: function(value)
        -- value
    },
    Create = function(self, parent, settings)
        local instance = {
            settings = utils.objectMerge(self.defaultSettings, settings),
            -- inside UIDropdownMenu paddings for parent frame idk why it's 16
            magicNumber = 17
        }
        setmetatable(instance, {__index = self})

        -- DropdownUniq should be real uniq, coz the build-in UIDropDownMenu.lua
        -- uses getglobal based on the frame name
        instance.f = CreateFrame("Frame", "DropdownUniq", parent, 'UIDropDownMenuTemplate')
        instance.f:SetPoint(instance.settings.anchor, instance.magicNumber, -2)

        UIDropDownMenu_Initialize(instance.f, function()
            instance:InitializeDropdown()
        end)

        local checkedOption = instance:_FindOption(instance.settings.value)
        if checkedOption then
            UIDropDownMenu_SetText(checkedOption.text, instance.f)
        else
            UIDropDownMenu_SetText(instance.settings.placeholderText, instance.f)
        end

        UIDropDownMenu_SetWidth(110, instance.f)

        return instance
    end,
    GetWidth = function(self)
        local midP = getglobal("DropdownUniqMiddle")

        return midP:GetWidth() + self.magicNumber
    end,
    _FindOption = function(self, value)
        for _, option in self.settings.options do
            if option.value == value then
                return option
            end
        end
    end,
    SetValue = function(self, value)
        UIDropDownMenu_SetText(value, self.f)
        self.settings.value = value
    end,
    InitializeDropdown = function(self, level)
        level = level or 1

        if level == 1 then
            for _, option in ipairs(self.settings.options) do
                local info = UIDropDownMenu_CreateInfo()

                info.text = option.text
                info.value = option.value
                info.checked = info.value == self.settings.value

                info.func = function()
                    local checkedOption = self:_FindOption(this.value)

                    UIDropDownMenu_SetText(checkedOption.text, self.f)
                    self.settings.value = checkedOption.value

                    if self.settings.onSelect then
                        self.settings.onSelect(checkedOption.value)
                    end
                end

                UIDropDownMenu_AddButton(info)
            end
        end

    end
}

TChatLib.UI.FramePlaceholder = {
    name = "FramePlaceholder",
    defaultSettings = {
        width = 30,
        height = 30,
        text = "",
    },
    Create = function(self, settings)
        local instance = {
            settings = utils.objectMerge(self.defaultSettings, settings)
        }
        setmetatable(instance, {__index = self})
        local f = CreateFrame("Frame", nil, UIParent)
        f:SetWidth(instance.settings.width)
        f:SetHeight(instance.settings.height)

        f:SetBackdrop(TChatLib.UI.Backdrop)
        f:SetBackdropColor(1, 1, 0, 0.55)
        f:SetBackdropBorderColor(255/255, 218/255, 185/255, 1)

        f:SetFrameStrata("TOOLTIP")
        f:EnableMouse(true)
        f:SetMovable(true)
        f:SetClampedToScreen(true)
        f:RegisterForDrag("LeftButton")

        f:SetPoint("CENTER", 0, 0)

        f:SetScript("OnDragStart", function()
            f:StartMoving()
            if instance.settings.onDrageEnd then
                local x = math.floor(f:GetLeft())
                local y = math.floor(UIParent:GetHeight()) - math.floor(f:GetTop())

                instance.settings.onDragStart(x, y)
            end
        end)
        f:SetScript("OnDragStop", function()
            f:StopMovingOrSizing()
            if instance.settings.onDragStop then
                local x = math.floor(f:GetLeft())
                local y = math.floor(UIParent:GetHeight()) - math.floor(f:GetTop())

                instance.settings.onDragStop(x, y)
            end
        end)

        f:Hide()
        instance.f = f

        local text = TChatLib.UI.Text:Create(f, {
            text = instance.settings.text,
            anchor = "LEFT"
        })
        text.text:SetPoint("LEFT", f, "LEFT", 12, 0)
        text.text:SetPoint("RIGHT", f, "RIGHT", -12, 0)

        return instance
    end,
    SetPointX = function(self, x)
        local y = math.floor(UIParent:GetHeight()) - math.floor(self.f:GetTop())
        self.f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, y)
    end,
    SetWidth = function(self, width)
        self.f:SetWidth(width)
    end,
    SetPointY = function(self, y)
        local x = math.floor(self.f:GetLeft())
        self.f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, -y)
    end,
    Show = function(self)
        self.f:Show()
    end,
    Hide = function(self)
        self.f:Hide()
    end
}

TChatLib.UI.Button = {
    name = "Button",
    defaultSettings = {
        minWidth = 100,
		padding = {0, 12, 0, 12},
		text = "",
		anchor = "LEFT",
		onClick = nil,
		height = 28
    },
    Create = function(self, parent, settings)
        local instance = {
            settings = utils.objectMerge(self.defaultSettings, settings),
			parent = parent
        }
        setmetatable(instance, {__index = self})

		self.f = instance:CreateFrame()

		return instance
	end,
	CreateFrame = function(self)
		local f = CreateFrame("Button", nil, self.parent)
		f:SetHeight(self.settings.height)

		local text = TChatLib.UI.Text:Create(f, {
			text = self.settings.text,
			anchor = "CENTER"
		})
		local textWidth = text:GetWidth()
		local buttonWidth = self.settings.padding[4] + textWidth + self.settings.padding[2]

		if self.settings.minWidth and buttonWidth < self.settings.minWidth then
			f:SetWidth(self.settings.minWidth)
		else
			f:SetWidth(buttonWidth)
		end

		f:SetBackdrop(TChatLib.UI.Backdrop)
		f:SetBackdropColor(0, 0, 0, 1)
		f:SetBackdropBorderColor(0.4, 0.4, 0.4, 1)

		if self.settings.onClick then
			f:SetScript("OnClick", self.settings.onClick)
		end

		return f
	end,
	SetPoint = function(self, x, y)
		self.f:SetPoint(self.settings.anchor, x, y)
	end,
	GetHeight = function(self)
		return self.settings.height
	end
}