local utils = TChatLib.utils

if not TabberChatDB then
    TabberChatDB = {}
end
if not TabberChatDB.isShow then
    TabberChatDB.isShow = {}
end
if not TabberChatDB.weight then
    TabberChatDB.weight = {}
end

if not TCNamespace then
    TCNamespace = {}
end

-- time in seconds then PM will dissapear 
TCNamespace.WHISPER_DISSAPEAR = 20
-- time in seconds when chat will unstick
TCNamespace.CHAT_UNSTICK = 20

local CommonStore = {
    GetDefaults = function()
        return {
            data = {
                showTabHelper = true,
                helperPosition = 'BOTTOMLEFT',
                enableChatReposition = false,
                chatPositionX = 0,
                chatPositionY = 0,
                enableCustomWidth = false,
                chatWidth = 270,
                enableModernChatDesign = false,
                enableChatFrameControls = true
            },
            onRestoreSubscribers = {}
        }
    end,
    New = function(self)
        local instance = self:GetDefaults()

        setmetatable(instance, {__index = self})

        return instance
    end,
    Set = function(self, key, value)
        self.data[key] = value
    end,
    Get = function(self, key)
        return self.data[key]
    end,
    GetRaw = function(self, key)
        -- где используется?
        local db = TabberChatDB

        local value = db[key]
        if value == nil then
            value = self.data[key]
        end
        return value
    end,
    Persist = function(self)
        local db = TabberChatDB

        for key, _ in pairs(self.data) do
            db[key] = self.data[key]
        end
    end,
    Restore = function(self)
        local db = TabberChatDB

        for key, _ in pairs(self.data) do
            if db[key] then
                self.data[key] = db[key]
            end
        end

        for _, funct in ipairs(self.onRestoreSubscribers) do
            funct()
        end
    end,
    onRestore = function(self, funct)
        table.insert(self.onRestoreSubscribers, funct)
    end
}

local Hue = {
    defaults = {
        data = {
            -- weight -  the lesser the number, the earlier the channel will be in the tab order
            -- isAllowed - is channel allowed rn e.g.
            --      trade channel isAllowed=false if you are not in city
            --      if chat allowed it shows in settings menu
            -- isShow - use channel in tab navigation
            -- type
            --      type = predefined like guild, say, party
            --      type = channel channels
            --      type = whisper
            Say = {prefix = "/say", name = "Say", show = "1", weight = 1, isAllowed = true, type = "predefined"},
            Party = {prefix = "/party", name = "Party", show = "1", weight = 2, isAllowed = false, type = "predefined"},
            Guild = {prefix = "/guild", name = "Guild", show = "1", weight = 3, isAllowed = false, type = "predefined"},
            Raid = {prefix = "/raid", name = "Raid", show = "1", weight = 4, isAllowed = false, type = "predefined"},
            Whisper = {prefix = "/w", name = "Whisper", show = "1", weight = 5, isAllowed = true, type = "whisper"}
        },
        whispers = {},
        maxWeight = 5,
    },
    addWhisper = function(self, targetName)
        self.whispers[targetName] = {
            targetName = string.lower(targetName),
            ts = utils.getTimestamp()
        }
    end,
    getActualWhispers = function(self)
        local res = {}
        for _, whisper in pairs(self.whispers) do
            local dTime = utils.getTimestamp() - whisper.ts
            if dTime < TCNamespace.WHISPER_DISSAPEAR then
                table.insert(res, whisper)
            end
        end

        return res
    end,
    Exists = function(self, name)
        return self.data[name] and true or false
    end,
    New = function(self)
        local instance = {
            data = self.defaults.data,
            maxWeight = self.defaults.maxWeight,
            whispers = self.defaults.whispers
        }

        setmetatable(instance, {__index = self})

        return instance
    end,
    GetWeightedList = function(self)
        local filteredChannels = {}

        for _, channel in pairs(self.data) do
            if channel.isAllowed then
                table.insert(filteredChannels, channel)
            end
        end

        table.sort(filteredChannels, function(left, right)
            local leftVal = tonumber(left.weight) or utils.huge
            local rightVal = tonumber(right.weight) or utils.huge

            return leftVal < rightVal
        end)

        return filteredChannels
    end,
    GetChats = function(self)
        local whispersList = self:getActualWhispers()
        local channelsList = self:GetWeightedList()
        local showedChannelsList = {}

        for _, channel in ipairs(channelsList) do
            if utils.tobool(channel.show) then
                table.insert(showedChannelsList, channel)
            end
        end

        local chats = {}

        for _, channel in ipairs(showedChannelsList) do
            if channel.type == 'whisper' then
                for _, whisp in ipairs(whispersList) do
                    local whisperChat = utils.objectMerge(channel, {
                        prefix = "/w "..whisp.targetName,
                        targetName = whisp.targetName
                    })

                    table.insert(chats, whisperChat)
                end
            else
                table.insert(chats, channel)
            end
        end

        return chats
    end,
    MoveWeight = function(self, option, direction)
        local list = self:GetWeightedList()

        for index, itemOption in ipairs(list) do
            local isFound = itemOption.name == option.name
            local spwOption = nil

            if isFound and direction == 'above' then
                local prevIndex = index - 1
                if prevIndex >= 0 then
                    spwOption = list[prevIndex]
                end
            end
            if isFound and direction == 'below' then
                local nextIndex = index + 1

                if nextIndex <= table.getn(list) then
                    spwOption = list[nextIndex]
                end
            end

            if spwOption then
                local t = spwOption.weight
                spwOption.weight = option.weight
                option.weight = t
            end
        end
    end,
    Add = function(self, name)
        if self:Exists(name) then
            return
        end

        self.data[name] = {
            name = name,
            prefix = nil,
            show = nil,
            weight = self.maxWeight + 1,
            isAllowed = nil,
            type = nil
        }
        self.maxWeight = self.maxWeight + 1
    end,
    Set = function(self, channelName, fieldName, fieldValue)
        if not self:Exists(channelName) then
            self:Add(channelName)
        end

        self.data[channelName][fieldName] = fieldValue
    end,
    -- TODO: validate available types
    SetIsAllowed = function(self, name, isAllowed)
        self:Set(name, "isAllowed", isAllowed)
    end,
    SetPrefix = function(self, name, prefix)
        self:Set(name, "prefix", prefix)
    end,
    SetWeight = function(self, name, weight)
        self:Set(name, "weight", weight)
    end,
    SetType = function(self, name, type)
        self:Set(name, "type", type)
    end,
    SetShow = function(self, name, isShow)
        self:Set(name, "show", isShow)
    end,
    Persist = function(self)
        local db = TabberChatDB

        for name, channel in self.data do
            db["isShow"][name] = channel.show
            db["weight"][name] = channel.weight
        end
    end,
    Restore = function(self)
        -- Restore from savedVariables
        local db = TabberChatDB

        for name, isShow in db.isShow do
            self:SetShow(name, isShow)
        end

        for name, weight in db.weight do
            self:SetWeight(name, weight)
        end

        local channels = self:GetWeightedList()
        local lastChannel = (channels[table.getn(channels)])
        self.maxWeight = lastChannel.weight
    end,
}


TCNamespace.commonStore = CommonStore:New()
TCNamespace.hue = Hue:New()
