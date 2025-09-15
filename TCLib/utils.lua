print("Math.mod", math.mod)
print("Math.fmod", math.fmod)
TChatLib.utils.math_mod = math.mod or math.fmod

-- math.huge is nil
TChatLib.utils.huge = 1e9

TChatLib.utils.getTimestamp = function()
    return time(date("!*t"))
end
TChatLib.utils.hookScript = function(frame, handlerName, callback)
    local oldHandler = frame:GetScript(handlerName)

    frame:SetScript(handlerName, function(...) -- luacheck: ignore 212

        if type(oldHandler) == 'function' then
            oldHandler(unpack(arg))
        end

        callback(unpack(arg))
    end)
end

TChatLib.utils.colorTextHex = function(text, hex)
    local msg = ("|cff"..hex..text.."|r")

    return msg
end

TChatLib.utils.colorText = function(text, color)
    local hex = string.format("%02x%02x%02x", color.r*255, color.g*255, color.b*255)
    local msg = ("|cff"..hex..text.."|r")

    return msg
end

TChatLib.utils.dump = function(o)
   if type(o) == 'table' then
      local s = '{ '
      for k,v in pairs(o) do
         if type(k) ~= 'number' then k = tostring(k) end
         s = s .. '['..k..'] = ' .. TChatLib.utils.dump(v) .. ','
      end
      return s .. '} '
   else
      return tostring(o)
   end
end

TChatLib.utils.tobool = function(v)
  return not (v == nil or v == false or v == 0)
end


TChatLib.utils.printDivider = " "
TChatLib.utils.print = function(...) -- luacheck: ignore 212
    local fullString = TChatLib.utils.colorTextHex("TabberChat: ", "bada55")
    for _, argItem in ipairs(arg) do
        fullString = fullString..TChatLib.utils.printDivider..tostring(argItem)
    end

    local targetChatFrame = nil
    for chatNumber = 1,7 do
        local name = GetChatWindowInfo(chatNumber)
        if name == "debug" then
            targetChatFrame = getglobal("ChatFrame"..chatNumber)
        end
    end

    if targetChatFrame then
        targetChatFrame:AddMessage(fullString)
    end

    print(fullString)
end

-- setTimeout
-- run callback after timeout
-- @param timeout - in seconds
TChatLib.utils.setTimeout = function(callback, timeout)
    local timer = CreateFrame("Frame")
    local dt = 0
    timer.isDestoryed = false

    timer.destroy = function()
        -- TODO: check UnregisterAllEvents instead of setting nil as handler(or together)
        timer.isDestoryed = true
        timer:SetScript("OnUpdate", nil)
        timer:Hide()
    end

    timer:SetScript("OnUpdate", function()
        dt = dt + arg1
        if dt > timeout then
            callback()
            if not timer.isDestoryed  then
                timer:destroy()
            end
        end
    end)
    timer:Show() -- start the OnUpdate

    return timer
end

local uniqTimersMap = {}
-- TODO: check can be callback as uniq id
TChatLib.utils.setThrottledTimeout = function(uniqId, callback, timeout)
    local prevTimer = uniqTimersMap[uniqId]

    if prevTimer and prevTimer.isDestoryed then
        uniqTimersMap[uniqId] = nil
    end

    if prevTimer then
        prevTimer:destroy()
        uniqTimersMap[uniqId] = nil
    end

    uniqTimersMap[uniqId] = TChatLib.utils.setTimeout(callback, timeout)
end

TChatLib.utils.objectMerge = function(...) -- luacheck: ignore 212
    local result = {}

    for _, obj in ipairs(arg) do
        for key, value in pairs(obj) do
            result[key] = value
        end
    end

    return result
end

TChatLib.utils.tableValues = function(obj)
    local result = {}

    for _, value in pairs(obj) do
        table.insert(result, value)
    end

    return result
end
