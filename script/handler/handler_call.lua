------------------------------------------------- Config --------------------------------------------------
local call_max_time = 300
CALL_IN, CALL_NUMBER = false, ""

-- 获取来电动作 (0:无 1:接听 2:挂断 3:接听后挂断 4:30秒接听)
local function getCallInAction()
    return nvm.get("CALL_IN_ACTION") or 0
end

------------------------------------------------- 核心回调 --------------------------------------------------

-- 强制开启来电显示功能 (核心修复！)
ril.request("AT+CLIP=1")

-- 电话拨入处理
local function callIncomingCallback(num)
    CALL_NUMBER = num or "unknown"
    log.info("handler_call.incoming", "收到来电:", CALL_NUMBER)

    -- 1. 白名单切卡拦截
    if isWhiteListNumber(CALL_NUMBER) then
        log.info("handler_call", "！！！命中白名单，执行切卡重启！！！")
        
        -- 立即挂断
        cc.hangUp(CALL_NUMBER)
        
        -- 切换卡槽
        local nextSlot = (sim.getId() == 0 and 1 or 0)
        sim.setId(nextSlot)
        
        -- 发送通知并重启
        util_notify.add({ 
            "拨号触发 <切换SIM>", 
            "操作号码: " .. CALL_NUMBER, 
            "目标卡槽: " .. (nextSlot == 1 and "副卡" or "主卡"),
            "5秒后重启...", "#CONTROL" 
        })
        
        sys.timerStart(sys.restart, 5000, "DIAL_SWITCH")
        return -- 拦截，不再向下运行
    end

    -- 2. 非白名单处理
    if getCallInAction() == 2 then
        cc.hangUp(num)
        util_notify.add({ "来电: " .. num, "动作: 拦截挂断", "#CALL" })
    else
        CALL_IN = true
        local delay = getCallInAction() == 4 and 30000 or 3000
        if getCallInAction() ~= 0 then
            sys.timerStart(cc.accept, delay, num)
        end
        util_notify.add({ "来电: " .. num, "动作: 等待处理", "#CALL" })
    end
end

-- 订阅消息
sys.subscribe("CALL_INCOMING", callIncomingCallback)

-- 接通与挂断
sys.subscribe("CALL_CONNECTED", function(num)
    CALL_IN = true
    audio.stop()
    sys.timerStart(cc.hangUp, call_max_time * 1000, num)
end)

sys.subscribe("CALL_DISCONNECTED", function()
    CALL_IN = false
    sys.timerStopAll(cc.hangUp)
    audio.stop()
end)

-- 铃声处理
ril.regUrc("RING", function()
    local vol = nvm.get("AUDIO_VOLUME") or 0
    if vol > 0 and not CALL_IN then 
        audio.play(4, "FILE", "/lua/audio_ring.mp3", vol) 
    end
end)

-- 状态灯
sys.taskInit(function()
    while true do
        if CALL_IN then
            sys.publish("LTE_LED_UPDATE", false) sys.wait(200)
            sys.publish("LTE_LED_UPDATE", true) sys.wait(200)
        else
            sys.wait(1000)
        end
    end
end)