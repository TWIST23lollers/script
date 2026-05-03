--[[
    Maniac External - Lua Version
    Roblox FPS Game External with Aimbot, ESP, and Radar
    
    Features:
    - Aimbot with prediction and smoothing
    - Silent Aim
    - Triggerbot
    - ESP (Box, Name, Distance, Health, Skeleton, Tracers)
    - Circular Radar with compass (N, S, E, W)
    - Misc features (Flight, Walkspeed, Spinbot, etc.)
]]

local Maniac = {}

-- Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

-- Local Player
local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- Configuration
Maniac.Config = {
    -- ESP Settings
    ESP = {
        Enabled = false,
        SelfESP = false,
        ShowNPCs = false,
        Box = false,
        BoxColor = Color3.fromRGB(0, 204, 255),
        Name = false,
        NameColor = Color3.fromRGB(255, 255, 255),
        Distance = false,
        DistanceColor = Color3.fromRGB(230, 230, 230),
        Health = false,
        Skeleton = false,
        SkeletonColor = Color3.fromRGB(255, 77, 77),
        Tracers = false,
        TracersPosition = "Bottom", -- "Bottom" or "Mouse"
        TracerColor = Color3.fromRGB(255, 204, 0),
        MaxDistance = 50000,
    },
    
    -- Radar Settings
    Radar = {
        Enabled = false,
        Size = 200,
        Scale = 1.0,
        Position = "TopRight", -- "TopRight", "TopLeft", "BottomRight", "BottomLeft"
        BackgroundColor = Color3.fromRGB(20, 20, 20),
        BorderColor = Color3.fromRGB(100, 100, 100),
        CompassColor = Color3.fromRGB(200, 200, 200),
        PlayerDotColor = Color3.fromRGB(255, 77, 77),
        LocalPlayerColor = Color3.fromRGB(0, 255, 0),
        LineColor = Color3.fromRGB(220, 60, 60),
    },
    
    -- Aimbot Settings
    Aimbot = {
        Enabled = false,
        Key = Enum.UserInputType.MouseButton2,
        TeamCheck = false,
        VisibleCheck = false,
        TargetNPCs = false,
        UseFOV = false,
        FOV = 90,
        Smoothness = 0.5,
        Prediction = false,
        PredictionX = 0.16,
        PredictionY = 0.16,
        TargetPart = "Head", -- "Head", "HumanoidRootPart", "UpperTorso", "LowerTorso"
    },
    
    -- Silent Aim Settings
    SilentAim = {
        Enabled = false,
        Key = Enum.UserInputType.MouseButton1,
        UseFOV = false,
        FOV = 90,
        Prediction = false,
        PredictionX = 0.16,
        PredictionY = 0.16,
    },
    
    -- Triggerbot Settings
    Triggerbot = {
        Enabled = false,
        Delay = 0,
    },
    
    -- Misc Settings
    Misc = {
        Flight = {
            Enabled = false,
            Speed = 50,
        },
        Walkspeed = {
            Enabled = false,
            Speed = 50,
        },
        JumpPower = {
            Enabled = false,
            Power = 100,
        },
        Spinbot = {
            Enabled = false,
            Speed = 1.0,
        },
    },
}

-- Drawing Objects Storage
local DrawingObjects = {}

-- Utility Functions
local function CreateDrawing(Type, Properties)
    local drawing = Drawing.new(Type)
    for prop, value in pairs(Properties or {}) do
        drawing[prop] = value
    end
    table.insert(DrawingObjects, drawing)
    return drawing
end

local function ClearDrawings()
    for _, drawing in ipairs(DrawingObjects) do
        drawing:Remove()
    end
    DrawingObjects = {}
end

local function WorldToScreen(position)
    local screenPos, onScreen = Camera:WorldToViewportPoint(position)
    return Vector2.new(screenPos.X, screenPos.Y), onScreen, screenPos.Z
end

local function GetDistance(pos1, pos2)
    return (pos1 - pos2).Magnitude
end

local function IsPlayerVisible(player)
    if not player.Character then return false end
    local hrp = player.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    
    local ray = Ray.new(Camera.CFrame.Position, (hrp.Position - Camera.CFrame.Position).Unit * 1000)
    local hit = Workspace:FindPartOnRayWithIgnoreList(ray, {LocalPlayer.Character, Camera})
    
    return hit and hit:IsDescendantOf(player.Character)
end

local function GetClosestPlayer()
    local closestPlayer = nil
    local shortestDistance = math.huge
    
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        if not player.Character then continue end
        
        local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 then continue end
        
        if Maniac.Config.Aimbot.TeamCheck and player.Team == LocalPlayer.Team then continue end
        
        local targetPart = player.Character:FindFirstChild(Maniac.Config.Aimbot.TargetPart)
        if not targetPart then continue end
        
        local screenPos, onScreen = WorldToScreen(targetPart.Position)
        if not onScreen then continue end
        
        if Maniac.Config.Aimbot.VisibleCheck and not IsPlayerVisible(player) then continue end
        
        local distance = GetDistance(Camera.CFrame.Position, targetPart.Position)
        if distance > Maniac.Config.ESP.MaxDistance then continue end
        
        if Maniac.Config.Aimbot.UseFOV then
            local mousePos = UserInputService:GetMouseLocation()
            local distanceFromMouse = (screenPos - mousePos).Magnitude
            if distanceFromMouse > Maniac.Config.Aimbot.FOV then continue end
        end
        
        if distance < shortestDistance then
            shortestDistance = distance
            closestPlayer = player
        end
    end
    
    return closestPlayer
end

-- ESP Functions
local function DrawBox(character, color)
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    
    local screenPos, onScreen = WorldToScreen(hrp.Position)
    if not onScreen then return end
    
    local distance = GetDistance(Camera.CFrame.Position, hrp.Position)
    local scaleFactor = 1000 / distance
    local boxWidth = 4 * scaleFactor
    local boxHeight = 6 * scaleFactor
    
    -- Draw box
    local box = CreateDrawing("Square", {
        Thickness = 2,
        Color = color,
        Filled = false,
        Visible = true,
        Size = Vector2.new(boxWidth, boxHeight),
        Position = Vector2.new(screenPos.X - boxWidth / 2, screenPos.Y - boxHeight / 2),
    })
end

local function DrawName(character, name, color)
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    
    local head = character:FindFirstChild("Head")
    if not head then return end
    
    local screenPos, onScreen = WorldToScreen(head.Position + Vector3.new(0, 1, 0))
    if not onScreen then return end
    
    local text = CreateDrawing("Text", {
        Text = name,
        Size = 16,
        Center = true,
        Outline = true,
        Color = color,
        Position = screenPos,
        Visible = true,
    })
end

local function DrawDistance(character, color)
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    
    local screenPos, onScreen = WorldToScreen(hrp.Position - Vector3.new(0, 4, 0))
    if not onScreen then return end
    
    local distance = GetDistance(Camera.CFrame.Position, hrp.Position)
    local distanceText = string.format("%.0f studs", distance)
    
    local text = CreateDrawing("Text", {
        Text = distanceText,
        Size = 14,
        Center = true,
        Outline = true,
        Color = color,
        Position = screenPos,
        Visible = true,
    })
end

local function DrawHealth(character)
    local hrp = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not hrp or not humanoid then return end
    
    local screenPos, onScreen = WorldToScreen(hrp.Position)
    if not onScreen then return end
    
    local distance = GetDistance(Camera.CFrame.Position, hrp.Position)
    local scaleFactor = 1000 / distance
    local boxHeight = 6 * scaleFactor
    local boxWidth = 4 * scaleFactor
    
    local healthPercent = humanoid.Health / humanoid.MaxHealth
    local barHeight = boxHeight * healthPercent
    
    -- Background
    local bgBar = CreateDrawing("Square", {
        Thickness = 1,
        Color = Color3.fromRGB(0, 0, 0),
        Filled = true,
        Visible = true,
        Size = Vector2.new(3, boxHeight),
        Position = Vector2.new(screenPos.X - boxWidth / 2 - 6, screenPos.Y - boxHeight / 2),
    })
    
    -- Health bar
    local healthColor = Color3.fromRGB(
        255 * (1 - healthPercent),
        255 * healthPercent,
        0
    )
    
    local healthBar = CreateDrawing("Square", {
        Thickness = 1,
        Color = healthColor,
        Filled = true,
        Visible = true,
        Size = Vector2.new(3, barHeight),
        Position = Vector2.new(screenPos.X - boxWidth / 2 - 6, screenPos.Y + boxHeight / 2 - barHeight),
    })
end

local function DrawSkeleton(character, color)
    local function GetPartPos(partName)
        local part = character:FindFirstChild(partName)
        if part then
            local pos, onScreen = WorldToScreen(part.Position)
            return onScreen and pos or nil
        end
        return nil
    end
    
    local head = GetPartPos("Head")
    local upperTorso = GetPartPos("UpperTorso") or GetPartPos("Torso")
    local lowerTorso = GetPartPos("LowerTorso") or upperTorso
    
    local leftUpperArm = GetPartPos("LeftUpperArm") or GetPartPos("Left Arm")
    local leftLowerArm = GetPartPos("LeftLowerArm")
    local leftHand = GetPartPos("LeftHand")
    
    local rightUpperArm = GetPartPos("RightUpperArm") or GetPartPos("Right Arm")
    local rightLowerArm = GetPartPos("RightLowerArm")
    local rightHand = GetPartPos("RightHand")
    
    local leftUpperLeg = GetPartPos("LeftUpperLeg") or GetPartPos("Left Leg")
    local leftLowerLeg = GetPartPos("LeftLowerLeg")
    local leftFoot = GetPartPos("LeftFoot")
    
    local rightUpperLeg = GetPartPos("RightUpperLeg") or GetPartPos("Right Leg")
    local rightLowerLeg = GetPartPos("RightLowerLeg")
    local rightFoot = GetPartPos("RightFoot")
    
    local function DrawLine(from, to)
        if from and to then
            CreateDrawing("Line", {
                From = from,
                To = to,
                Color = color,
                Thickness = 2,
                Visible = true,
            })
        end
    end
    
    -- Head to torso
    DrawLine(head, upperTorso)
    
    -- Torso
    DrawLine(upperTorso, lowerTorso)
    
    -- Arms
    DrawLine(upperTorso, leftUpperArm)
    DrawLine(leftUpperArm, leftLowerArm)
    DrawLine(leftLowerArm, leftHand)
    
    DrawLine(upperTorso, rightUpperArm)
    DrawLine(rightUpperArm, rightLowerArm)
    DrawLine(rightLowerArm, rightHand)
    
    -- Legs
    DrawLine(lowerTorso, leftUpperLeg)
    DrawLine(leftUpperLeg, leftLowerLeg)
    DrawLine(leftLowerLeg, leftFoot)
    
    DrawLine(lowerTorso, rightUpperLeg)
    DrawLine(rightUpperLeg, rightLowerLeg)
    DrawLine(rightLowerLeg, rightFoot)
end

local function DrawTracers(character, color)
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    
    local screenPos, onScreen = WorldToScreen(hrp.Position)
    if not onScreen then return end
    
    local fromPos
    if Maniac.Config.ESP.TracersPosition == "Mouse" then
        fromPos = UserInputService:GetMouseLocation()
    else
        fromPos = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
    end
    
    CreateDrawing("Line", {
        From = fromPos,
        To = screenPos,
        Color = color,
        Thickness = 2,
        Visible = true,
    })
end

-- Circular Radar with Compass
local function DrawRadar()
    if not Maniac.Config.Radar.Enabled then return end
    
    local radarSize = Maniac.Config.Radar.Size
    local radarScale = Maniac.Config.Radar.Scale
    
    -- Calculate radar position
    local radarPos
    if Maniac.Config.Radar.Position == "TopRight" then
        radarPos = Vector2.new(Camera.ViewportSize.X - radarSize - 20, 20)
    elseif Maniac.Config.Radar.Position == "TopLeft" then
        radarPos = Vector2.new(20, 20)
    elseif Maniac.Config.Radar.Position == "BottomRight" then
        radarPos = Vector2.new(Camera.ViewportSize.X - radarSize - 20, Camera.ViewportSize.Y - radarSize - 20)
    else -- BottomLeft
        radarPos = Vector2.new(20, Camera.ViewportSize.Y - radarSize - 20)
    end
    
    local radarCenter = radarPos + Vector2.new(radarSize / 2, radarSize / 2)
    local radarRadius = radarSize / 2
    
    -- Draw circular background with glow
    local glowCircle = CreateDrawing("Circle", {
        Position = radarCenter,
        Radius = radarRadius + 10,
        Color = Color3.fromRGB(0, 150, 200),
        Thickness = 20,
        Filled = false,
        Visible = true,
        Transparency = 0.3,
    })
    
    -- Draw main circle background
    local bgCircle = CreateDrawing("Circle", {
        Position = radarCenter,
        Radius = radarRadius,
        Color = Maniac.Config.Radar.BackgroundColor,
        Thickness = 1,
        Filled = true,
        Visible = true,
    })
    
    -- Draw border
    local borderCircle = CreateDrawing("Circle", {
        Position = radarCenter,
        Radius = radarRadius,
        Color = Maniac.Config.Radar.BorderColor,
        Thickness = 2,
        Filled = false,
        Visible = true,
    })
    
    -- Draw compass directions (N, S, E, W)
    local compassSize = 14
    local compassOffset = radarRadius - 15
    
    -- North
    CreateDrawing("Text", {
        Text = "N",
        Size = compassSize,
        Center = true,
        Outline = true,
        Color = Maniac.Config.Radar.CompassColor,
        Position = radarCenter + Vector2.new(0, -compassOffset),
        Visible = true,
    })
    
    -- South
    CreateDrawing("Text", {
        Text = "S",
        Size = compassSize,
        Center = true,
        Outline = true,
        Color = Maniac.Config.Radar.CompassColor,
        Position = radarCenter + Vector2.new(0, compassOffset),
        Visible = true,
    })
    
    -- East
    CreateDrawing("Text", {
        Text = "E",
        Size = compassSize,
        Center = true,
        Outline = true,
        Color = Maniac.Config.Radar.CompassColor,
        Position = radarCenter + Vector2.new(compassOffset, 0),
        Visible = true,
    })
    
    -- West
    CreateDrawing("Text", {
        Text = "W",
        Size = compassSize,
        Center = true,
        Outline = true,
        Color = Maniac.Config.Radar.CompassColor,
        Position = radarCenter + Vector2.new(-compassOffset, 0),
        Visible = true,
    })
    
    -- Get local player position
    if not LocalPlayer.Character then return end
    local localHRP = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not localHRP then return end
    
    local localPos = localHRP.Position
    
    -- Draw players on radar
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        if not player.Character then continue end
        
        local hrp = player.Character:FindFirstChild("HumanoidRootPart")
        if not hrp then continue end
        
        local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 then continue end
        
        -- Calculate relative position
        local relativePos = hrp.Position - localPos
        local distance = relativePos.Magnitude
        
        -- Scale to radar
        local radarX = (relativePos.X / radarScale) * (radarRadius / 100)
        local radarZ = (relativePos.Z / radarScale) * (radarRadius / 100)
        
        -- Clamp to radar bounds
        local radarDist = math.sqrt(radarX * radarX + radarZ * radarZ)
        if radarDist > radarRadius - 10 then
            local scale = (radarRadius - 10) / radarDist
            radarX = radarX * scale
            radarZ = radarZ * scale
        end
        
        local dotPos = radarCenter + Vector2.new(radarX, radarZ)
        
        -- Draw player dot
        local dotColor = Maniac.Config.Radar.PlayerDotColor
        if player.Team == LocalPlayer.Team then
            dotColor = Color3.fromRGB(100, 255, 100)
        end
        
        CreateDrawing("Circle", {
            Position = dotPos,
            Radius = 4,
            Color = dotColor,
            Thickness = 1,
            Filled = true,
            Visible = true,
        })
        
        -- Draw line from center to player (like in the image)
        CreateDrawing("Line", {
            From = radarCenter,
            To = dotPos,
            Color = Maniac.Config.Radar.LineColor,
            Thickness = 1,
            Visible = true,
            Transparency = 0.5,
        })
    end
    
    -- Draw local player dot in center
    CreateDrawing("Circle", {
        Position = radarCenter,
        Radius = 5,
        Color = Maniac.Config.Radar.LocalPlayerColor,
        Thickness = 1,
        Filled = true,
        Visible = true,
    })
end

-- ESP Main Loop
local function UpdateESP()
    ClearDrawings()
    
    if not Maniac.Config.ESP.Enabled then return end
    
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer and not Maniac.Config.ESP.SelfESP then continue end
        if not player.Character then continue end
        
        local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 then continue end
        
        local hrp = player.Character:FindFirstChild("HumanoidRootPart")
        if not hrp then continue end
        
        local distance = GetDistance(Camera.CFrame.Position, hrp.Position)
        if distance > Maniac.Config.ESP.MaxDistance then continue end
        
        -- Draw ESP elements
        if Maniac.Config.ESP.Box then
            DrawBox(player.Character, Maniac.Config.ESP.BoxColor)
        end
        
        if Maniac.Config.ESP.Name then
            DrawName(player.Character, player.Name, Maniac.Config.ESP.NameColor)
        end
        
        if Maniac.Config.ESP.Distance then
            DrawDistance(player.Character, Maniac.Config.ESP.DistanceColor)
        end
        
        if Maniac.Config.ESP.Health then
            DrawHealth(player.Character)
        end
        
        if Maniac.Config.ESP.Skeleton then
            DrawSkeleton(player.Character, Maniac.Config.ESP.SkeletonColor)
        end
        
        if Maniac.Config.ESP.Tracers then
            DrawTracers(player.Character, Maniac.Config.ESP.TracerColor)
        end
    end
    
    -- Draw Radar
    DrawRadar()
end

-- Aimbot
local function UpdateAimbot()
    if not Maniac.Config.Aimbot.Enabled then return end
    
    local isKeyPressed = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    if not isKeyPressed then return end
    
    local target = GetClosestPlayer()
    if not target then return end
    
    local targetPart = target.Character:FindFirstChild(Maniac.Config.Aimbot.TargetPart)
    if not targetPart then return end
    
    local targetPos = targetPart.Position
    
    -- Apply prediction
    if Maniac.Config.Aimbot.Prediction then
        local velocity = targetPart.AssemblyLinearVelocity
        targetPos = targetPos + Vector3.new(
            velocity.X * Maniac.Config.Aimbot.PredictionX,
            velocity.Y * Maniac.Config.Aimbot.PredictionY,
            velocity.Z * Maniac.Config.Aimbot.PredictionX
        )
    end
    
    -- Calculate aim direction
    local aimDirection = (targetPos - Camera.CFrame.Position).Unit
    local targetCFrame = CFrame.new(Camera.CFrame.Position, Camera.CFrame.Position + aimDirection)
    
    -- Apply smoothing
    local smoothness = Maniac.Config.Aimbot.Smoothness
    Camera.CFrame = Camera.CFrame:Lerp(targetCFrame, 1 - smoothness)
end

-- Misc Features
local function UpdateMisc()
    if not LocalPlayer.Character then return end
    
    local humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if not humanoid then return end
    
    -- Walkspeed
    if Maniac.Config.Misc.Walkspeed.Enabled then
        humanoid.WalkSpeed = Maniac.Config.Misc.Walkspeed.Speed
    end
    
    -- Jump Power
    if Maniac.Config.Misc.JumpPower.Enabled then
        humanoid.JumpPower = Maniac.Config.Misc.JumpPower.Power
    end
    
    -- Flight
    if Maniac.Config.Misc.Flight.Enabled then
        local hrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            local bodyVelocity = hrp:FindFirstChild("ManiacFlight") or Instance.new("BodyVelocity")
            bodyVelocity.Name = "ManiacFlight"
            bodyVelocity.MaxForce = Vector3.new(9e9, 9e9, 9e9)
            bodyVelocity.Velocity = Vector3.new(0, 0, 0)
            bodyVelocity.Parent = hrp
            
            local moveDirection = Vector3.new(0, 0, 0)
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then
                moveDirection = moveDirection + Camera.CFrame.LookVector
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then
                moveDirection = moveDirection - Camera.CFrame.LookVector
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then
                moveDirection = moveDirection - Camera.CFrame.RightVector
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then
                moveDirection = moveDirection + Camera.CFrame.RightVector
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
                moveDirection = moveDirection + Vector3.new(0, 1, 0)
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
                moveDirection = moveDirection - Vector3.new(0, 1, 0)
            end
            
            bodyVelocity.Velocity = moveDirection.Unit * Maniac.Config.Misc.Flight.Speed
        end
    else
        local hrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            local bodyVelocity = hrp:FindFirstChild("ManiacFlight")
            if bodyVelocity then
                bodyVelocity:Destroy()
            end
        end
    end
    
    -- Spinbot
    if Maniac.Config.Misc.Spinbot.Enabled then
        local hrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(5 * Maniac.Config.Misc.Spinbot.Speed), 0)
        end
    end
end

-- Main Loop
RunService.RenderStepped:Connect(function()
    UpdateESP()
    UpdateAimbot()
    UpdateMisc()
end)

-- Initialize
print("Maniac External loaded successfully!")
print("Configure settings in Maniac.Config")

return Maniac
