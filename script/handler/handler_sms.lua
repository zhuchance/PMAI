--- 判断一个元素是否在一个表中
local function isElementInTable(myTable, target)
    for _, value in ipairs(myTable) do
        if value == target then return true end
    end
    return false
end

--- 号码清洗：去掉空格、横杠、+86
local function cleanNumber(n)
    if not n then return "" end
    return n:gsub("%s+", ""):gsub("%-", ""):gsub("^%+86", "")
end

--- 判断号码是否符合要求
local function checkNumber(number)
    if number == nil or type(number) ~= "string" then return false end
    if number:len() < 5 then return false end
    return true
end

--- 【全局函数】判断是否为白名单
function isWhiteListNumber(sender_number)
    if type(config.SMS_CONTROL_WHITELIST_NUMBERS) ~= "table" or #config.SMS_CONTROL_WHITELIST_NUMBERS == 0 then
        return false
    end
    local target = cleanNumber(sender_number)
    for _, value in ipairs(config.SMS_CONTROL_WHITELIST_NUMBERS) do
        if cleanNumber(value) == target then
            return true
        end
    end
    return false
end

--- 短信内容匹配
local function smsContentMatcher(sender_number, sms_content)
    if not isWhiteListNumber(sender_number) then return end

    if sms_content == "SIMSWITCH" then
        local nextSlot = (sim.getId() == 0 and 1 or 0)
        util_notify.add({ sender_number .. " 触发 <切换SIM>", "正在重启...", "#CONTROL" })
        sim.setId(nextSlot)
        sys.timerStart(sys.restart, 5000, "SIMSWITCH")
    elseif sms_content == "CCFC,?" then
        ril.request("AT+CCFC=4,2")
        util_notify.add({ sender_number .. " 查询呼转状态", "#CONTROL" })
    end
    -- 其他指令 (CALL/SMS) 保持原样...
end

--- 短信回调
local function smsCallback(sender_number, sms_content, datetime)
    log.info("handler_sms", sender_number, sms_content)
    util_notify.add({ sms_content, "", "发件: " .. sender_number, "#SMS" })
    sys.taskInit(smsContentMatcher, sender_number, sms_content)
    -- 验证码提取逻辑...
    if sms_content:match("验证码") then
        local code = sms_content:match("%d%d%d%d+")
        if code then audio.setTTSSpeed(65) audio.play(5, "TTS", "验证码" .. code) end
    end
end

sms.setNewSmsCb(smsCallback)

-- 存储管理
ril.regUrc("+CIEV", function(data)
    if string.find(data, "SMSFULL") then ril.request("AT+CMGD=1,4") end
end)