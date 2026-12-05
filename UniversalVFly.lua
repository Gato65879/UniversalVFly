-- Universal VFly - Avioneta (prototipo)
-- Controles PC: W/S acelerar-frenar, A/D girar, E/Q subir-bajar.
-- Incluye controles táctiles. Requiere un vehículo cuya física pueda controlar el cliente.
-- No garantiza compatibilidad con todos los juegos, vehículos o ejecutores.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Evita duplicar la interfaz si se ejecuta más de una vez.
local oldGui = playerGui:FindFirstChild("UniversalVFly")
if oldGui then oldGui:Destroy() end

local flying = false
local speed = 0
local maxSpeed = 100
local acceleration = 35
local verticalSpeed = 35
local keys = {W=false, A=false, S=false, D=false, E=false, Q=false}

local attachment, linearVelocity, alignOrientation
local currentRoot

local gui = Instance.new("ScreenGui")
gui.Name = "UniversalVFly"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(190, 58)
main.Position = UDim2.new(0, 18, 0.38, 0)
main.BackgroundColor3 = Color3.fromRGB(22, 27, 38)
main.BorderSizePixel = 0
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)

local toggle = Instance.new("TextButton")
toggle.Size = UDim2.new(1, -12, 1, -12)
toggle.Position = UDim2.fromOffset(6, 6)
toggle.Text = "VFLY: OFF"
toggle.TextColor3 = Color3.new(1, 1, 1)
toggle.TextSize = 16
toggle.Font = Enum.Font.GothamBold
toggle.BackgroundColor3 = Color3.fromRGB(165, 48, 48)
toggle.BorderSizePixel = 0
toggle.Parent = main
Instance.new("UICorner", toggle).CornerRadius = UDim.new(0, 8)

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(210, 178)
panel.Position = UDim2.new(0, 18, 0.52, 0)
panel.BackgroundColor3 = Color3.fromRGB(22, 27, 38)
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)

local function makeTouchButton(label, key, x, y)
    local button = Instance.new("TextButton")
    button.Size = UDim2.fromOffset(58, 44)
    button.Position = UDim2.fromOffset(x, y)
    button.Text = label
    button.TextSize = 16
    button.Font = Enum.Font.GothamBold
    button.TextColor3 = Color3.new(1, 1, 1)
    button.BackgroundColor3 = Color3.fromRGB(55, 75, 105)
    button.BorderSizePixel = 0
    button.Parent = panel
    Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)

    button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            keys[key] = true
        end
    end)
    button.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            keys[key] = false
        end
    end)
end

makeTouchButton("W ▲", "W", 76, 8)
makeTouchButton("A ◀", "A", 8, 62)
makeTouchButton("S ▼", "S", 76, 62)
makeTouchButton("D ▶", "D", 144, 62)
makeTouchButton("E +", "E", 8, 118)
makeTouchButton("Q −", "Q", 144, 118)

local function getVehicle()
    local character = player.Character
    if not character then return nil end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or not humanoid.SeatPart then return nil end

    local seat = humanoid.SeatPart
    local model = seat:FindFirstAncestorOfClass("Model")
    if not model then return nil end
    local root = model.PrimaryPart or seat
    return model, seat, root
end

local function stopFlight()
    flying = false
    speed = 0
    panel.Visible = false
    toggle.Text = "VFLY: OFF"
    toggle.BackgroundColor3 = Color3.fromRGB(165, 48, 48)

    if linearVelocity then linearVelocity:Destroy(); linearVelocity = nil end
    if alignOrientation then alignOrientation:Destroy(); alignOrientation = nil end
    if attachment then attachment:Destroy(); attachment = nil end
    currentRoot = nil
    for key in pairs(keys) do keys[key] = false end
end

local function startFlight()
    local _, _, root = getVehicle()
    if not root then
        toggle.Text = "ENTRA EN UN VEHÍCULO"
        task.delay(1.5, function()
            if not flying and toggle.Parent then toggle.Text = "VFLY: OFF" end
        end)
        return
    end

    currentRoot = root
    attachment = Instance.new("Attachment")
    attachment.Name = "VFlyAttachment"
    attachment.Parent = root

    linearVelocity = Instance.new("LinearVelocity")
    linearVelocity.Name = "VFlyVelocity"
    linearVelocity.Attachment0 = attachment
    linearVelocity.RelativeTo = Enum.ActuatorRelativeTo.World
    linearVelocity.MaxForce = 1e8
    linearVelocity.VectorVelocity = Vector3.zero
    linearVelocity.Parent = root

    alignOrientation = Instance.new("AlignOrientation")
    alignOrientation.Name = "VFlyOrientation"
    alignOrientation.Attachment0 = attachment
    alignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
    alignOrientation.MaxTorque = 1e8
    alignOrientation.Responsiveness = 8
    alignOrientation.Parent = root

    flying = true
    panel.Visible = true
    toggle.Text = "VFLY: ON"
    toggle.BackgroundColor3 = Color3.fromRGB(35, 145, 85)
end

toggle.Activated:Connect(function()
    if flying then
        stopFlight()
    else
        startFlight()
    end
end)

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    local name = input.KeyCode.Name
    if keys[name] ~= nil then keys[name] = true end
end)

UserInputService.InputEnded:Connect(function(input)
    local name = input.KeyCode.Name
    if keys[name] ~= nil then keys[name] = false end
end)

RunService.Heartbeat:Connect(function(dt)
    if not flying then return end

    local _, seat, root = getVehicle()
    if not seat or not root or root ~= currentRoot
        or not linearVelocity or not alignOrientation then
        stopFlight()
        return
    end

    local throttle = (keys.W and 1 or 0) - (keys.S and 1 or 0)
    speed = math.clamp(speed + throttle * acceleration * dt, 0, maxSpeed)

    local turn = (keys.A and 1 or 0) - (keys.D and 1 or 0)
    local vertical = (keys.E and 1 or 0) - (keys.Q and 1 or 0)

    local cf = root.CFrame
    linearVelocity.VectorVelocity =
        cf.LookVector * speed + Vector3.new(0, vertical * verticalSpeed, 0)

    local bank = math.rad(-turn * 25)
    local pitch = math.rad(-vertical * 10)
    alignOrientation.CFrame =
        (CFrame.lookAt(root.Position, root.Position + cf.LookVector)
            * CFrame.Angles(pitch, 0, bank)).Rotation
end)

player.CharacterRemoving:Connect(stopFlight)
