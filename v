local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local minFPS = 30
local emergencyFPS = 20 -- حد الطوارئ للتنظيف الكامل

-- ===== متغيرات التنظيف =====
local lastFPS = 60
local cleanupRunning = false
local emergencyCleanupDone = false
local frameCount = 0
local lastTime = tick()
local currentFPS = 60

-- ===== واجهة المستخدم =====
local fpsGui = Instance.new("ScreenGui")
fpsGui.Name = "FPSMonitor"
fpsGui.ResetOnSpawn = false
fpsGui.Parent = LocalPlayer.PlayerGui

-- إطار رئيسي
local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 160, 0, 80)
mainFrame.Position = UDim2.new(0, 10, 0, 10)
mainFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
mainFrame.BackgroundTransparency = 0.3
mainFrame.Parent = fpsGui

local corner1 = Instance.new("UICorner")
corner1.CornerRadius = UDim.new(0, 8)
corner1.Parent = mainFrame

-- عداد FPS
local fpsLabel = Instance.new("TextLabel")
fpsLabel.Size = UDim2.new(1, 0, 0.5, 0)
fpsLabel.Position = UDim2.new(0, 0, 0, 0)
fpsLabel.BackgroundTransparency = 1
fpsLabel.TextColor3 = Color3.fromRGB(0, 255, 100)
fpsLabel.TextScaled = true
fpsLabel.Font = Enum.Font.GothamBold
fpsLabel.Text = "FPS: --"
fpsLabel.Parent = mainFrame

-- حالة التنظيف
local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, 0, 0.5, 0)
statusLabel.Position = UDim2.new(0, 0, 0.5, 0)
statusLabel.BackgroundTransparency = 1
statusLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
statusLabel.TextScaled = true
statusLabel.Font = Enum.Font.Gotham
statusLabel.Text = "✅ جاهز"
statusLabel.Parent = mainFrame

-- ===== دالة التنظيف العادي =====
local function normalCleanup()
    if cleanupRunning then return end
    cleanupRunning = true
    statusLabel.Text = "🧹 تنظيف..."
    statusLabel.TextColor3 = Color3.fromRGB(255, 200, 0)

    -- إيقاف الجسيمات المؤقتة
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("ParticleEmitter") then
            obj.Enabled = false
            task.delay(2, function()
                if obj and obj.Parent then
                    obj.Enabled = true
                end
            end)
        end
        if obj:IsA("Trail") then
            obj.Enabled = false
            task.delay(1, function()
                if obj and obj.Parent then
                    obj.Enabled = true
                end
            end)
        end
    end

    -- تقليل مسافة الصوت
    for _, sound in ipairs(workspace:GetDescendants()) do
        if sound:IsA("Sound") then
            sound.RollOffMaxDistance = 40
        end
    end

    task.wait(0.5)
    cleanupRunning = false
    statusLabel.Text = "✅ جاهز"
    statusLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
end

-- ===== دالة التنظيف الطارئ الكامل =====
local function emergencyCleanup()
    if cleanupRunning then return end
    cleanupRunning = true
    statusLabel.Text = "🚨 تنظيف طارئ!"
    statusLabel.TextColor3 = Color3.fromRGB(255, 50, 50)

    -- تعطيل كل التأثيرات البصرية
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or
           obj:IsA("SelectionBox") or obj:IsA("BillboardGui") then
            obj.Enabled = false
        end

        -- إزالة الإضاءة الزائدة
        if obj:IsA("PointLight") or obj:IsA("SpotLight") or
           obj:IsA("SurfaceLight") then
            obj.Enabled = false
        end

        -- تبسيط الأصوات
        if obj:IsA("Sound") then
            obj.RollOffMaxDistance = 20
            if not obj.IsPlaying then
                obj:Stop()
            end
        end
    end

    -- تعطيل تأثيرات الإضاءة
    for _, effect in ipairs(Lighting:GetChildren()) do
        if effect:IsA("BlurEffect") or effect:IsA("DepthOfFieldEffect") or
           effect:IsA("SunRaysEffect") or effect:IsA("ColorCorrectionEffect") or
           effect:IsA("BloomEffect") then
            effect.Enabled = false
        end
    end

    -- تقليل جودة الرندر
    settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
    Lighting.GlobalShadows = false

    warn("[Cleaner] ⚡ تم إجراء التنظيف الطارئ الكامل!")

    task.wait(1)
    cleanupRunning = false
    statusLabel.Text = "⚡ طوارئ فعّال"
    statusLabel.TextColor3 = Color3.fromRGB(255, 100, 0)
end

-- ===== تنظيف الجرافيكس الأولي =====
local function optimizeGraphics()
    settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
    Lighting.GlobalShadows = false
    Lighting.FogEnd = 1200

    for _, effect in ipairs(Lighting:GetChildren()) do
        if effect:IsA("BlurEffect") or effect:IsA("DepthOfFieldEffect") or
           effect:IsA("SunRaysEffect") or effect:IsA("ColorCorrectionEffect") or
           effect:IsA("BloomEffect") then
            effect.Enabled = false
        end
    end
end

-- ===== التنظيف المستمر التلقائي (كل 30 ثانية) =====
task.spawn(function()
    while true do
        task.wait(30)
        if currentFPS >= minFPS then
            normalCleanup()
            print("[AutoCleaner] 🔄 تنظيف دوري تلقائي")
        end
    end
end)

-- ===== الحلقة الرئيسية لمراقبة الـ FPS =====
RunService.RenderStepped:Connect(function(deltaTime)
    frameCount += 1
    local now = tick()
    local elapsed = now - lastTime

    if elapsed >= 1 then
        currentFPS = math.floor(frameCount / elapsed)
        frameCount = 0
        lastTime = now

        -- تحديث العرض
        fpsLabel.Text = "FPS: " .. currentFPS

        -- تلوين حسب الحالة
        if currentFPS >= 45 then
            fpsLabel.TextColor3 = Color3.fromRGB(0, 255, 100)
        elseif currentFPS >= minFPS then
            fpsLabel.TextColor3 = Color3.fromRGB(255, 165, 0)
        else
            fpsLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
        end

        -- كشف الانخفاض المفاجئ (أكثر من 20 FPS دفعة واحدة)
        local fpsDrop = lastFPS - currentFPS
        if fpsDrop >= 20 and currentFPS < minFPS then
            warn("[FPS Monitor] ⚠️ انخفاض مفاجئ! من " .. lastFPS .. " إلى " .. currentFPS)
            emergencyCleanup()
        elseif currentFPS <= emergencyFPS then
            -- FPS وصل للحد الحرج
            emergencyCleanup()
        elseif currentFPS < minFPS and not cleanupRunning then
            normalCleanup()
        end

        lastFPS = currentFPS
    end
end)

-- ===== تشغيل التحسينات الأولية =====
optimizeGraphics()
print("[FPS Optimizer] ✅ تم التفعيل | تنظيف دوري كل 30 ثانية")
print("[FPS Optimizer] حد التنظيف العادي: " .. minFPS .. " FPS")
print("[FPS Optimizer] حد التنظيف الطارئ: " .. emergencyFPS .. " FPS")
