-- Universal VFly: modo avioneta (prototipo)
-- W/S = potencia | A/D = alabeo y giro | E/Q = cabeceo arriba/abajo
-- Requiere que el vehículo esté bajo autoridad de física del cliente.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local previous = playerGui:FindFirstChild("UniversalVFly")
if previous then previous:Destroy() end

local held = {W=false,A=false,S=false,D=false,E=false,Q=false}
local active = false
local root, attachment, force, align
local speed = 0
local heading = Vector3.new(0,0,-1)
local pitch = 0
local bank = 0
-- Ajustes de vuelo
local MAX_SPEED = 155
local THROTTLE_ACCEL = 38
local PITCH_RATE = math.rad(42)
local MAX_PITCH = math.rad(24)
local PITCH_RETURN = 2.4
local BANK_MAX = math.rad(42)
local BANK_RATE = math.rad(95)
local YAW_RATE = math.rad(48)
local LIFT_AT_CRUISE = 0.85
local CRUISE_SPEED = 50 -- aproximadamente 50 mph en escala de Roblox
local DRAG = 0.12

local gui = Instance.new("ScreenGui")
gui.Name = "UniversalVFly"
gui.ResetOnSpawn = false
gui.Parent = playerGui
local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(198,58)
panel.Position = UDim2.new(0,14,0.38,0)
panel.BackgroundColor3 = Color3.fromRGB(23,29,40)
panel.BorderSizePixel = 0
panel.Parent = gui
Instance.new("UICorner",panel).CornerRadius = UDim.new(0,10)
local toggle = Instance.new("TextButton")
toggle.Size = UDim2.new(1,-12,1,-12)
toggle.Position = UDim2.fromOffset(6,6)
toggle.Text = "AVIONETA: OFF"
toggle.TextColor3 = Color3.new(1,1,1)
toggle.TextSize = 15
toggle.Font = Enum.Font.GothamBold
toggle.BackgroundColor3 = Color3.fromRGB(160,48,48)
toggle.BorderSizePixel = 0
toggle.Parent = panel
Instance.new("UICorner",toggle).CornerRadius = UDim.new(0,8)
local controls = Instance.new("Frame")
controls.Size = UDim2.fromOffset(210,174)
controls.Position = UDim2.new(0,14,0.52,0)
controls.BackgroundColor3 = Color3.fromRGB(23,29,40)
controls.BorderSizePixel = 0
controls.Visible = false
controls.Parent = gui
Instance.new("UICorner",controls).CornerRadius = UDim.new(0,10)
local function addTouchButton(label,key,x,y)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(62,44)
    b.Position = UDim2.fromOffset(x,y)
    b.Text = label
    b.TextSize = 13
    b.Font = Enum.Font.GothamBold
    b.TextColor3 = Color3.new(1,1,1)
    b.BackgroundColor3 = Color3.fromRGB(55,76,106)
    b.BorderSizePixel = 0
    b.Parent = controls
    Instance.new("UICorner",b).CornerRadius = UDim.new(0,8)
    b.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            held[key] = true
        end
    end)
    b.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            held[key] = false
        end
    end)
end
addTouchButton("W +","W",74,7)
addTouchButton("A ◀","A",7,61)
addTouchButton("S −","S",74,61)
addTouchButton("D ▶","D",141,61)
addTouchButton("E ↑","E",7,116)
addTouchButton("Q ↓","Q",141,116)
local function getVehicle()
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local seat = humanoid and humanoid.SeatPart
    if not seat then return nil end
    local model = seat:FindFirstAncestorOfClass("Model")
    if not model then return nil end
    return seat, model.PrimaryPart or seat
end

local function resetKeys()
    for key in pairs(held) do held[key] = false end
end
local function stopFlight()
    active = false
    controls.Visible = false
    toggle.Text = "AVIONETA: OFF"
    toggle.BackgroundColor3 = Color3.fromRGB(160,48,48)
    if align then align:Destroy(); align=nil end
    if force then force:Destroy(); force=nil end
    if attachment then attachment:Destroy(); attachment=nil end
    root = nil
    speed, pitch, bank = 0,0,0
    resetKeys()
end
local function startFlight()
    local seat, vehicleRoot = getVehicle()
    if not seat or not vehicleRoot then
        toggle.Text = "ENTRA EN UN AUTO"
        task.delay(1.4,function()
            if toggle.Parent and not active then toggle.Text = "AVIONETA: OFF" end
        end)
        return
    end
    root = vehicleRoot
    local look = root.CFrame.LookVector
    local flat = Vector3.new(look.X,0,look.Z)
    heading = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0,0,-1)
    speed = math.clamp(root.AssemblyLinearVelocity:Dot(heading),0,MAX_SPEED)
    pitch, bank = 0,0

    attachment = Instance.new("Attachment")
    attachment.Name = "VFlyAirAttachment"
    attachment.Parent = root
    force = Instance.new("VectorForce")
    force.Name = "VFlyAirForce"
    force.Attachment0 = attachment
    force.RelativeTo = Enum.ActuatorRelativeTo.World
    force.ApplyAtCenterOfMass = true
    force.Parent = root
    align = Instance.new("AlignOrientation")
    align.Name = "VFlyAirOrientation"
    align.Attachment0 = attachment
    align.Mode = Enum.OrientationAlignmentMode.OneAttachment
    align.MaxTorque = math.max(root.AssemblyMass * 18000,150000)
    align.Responsiveness = 7
    align.RigidityEnabled = false
    align.Parent = root

    active = true
    controls.Visible = true
    toggle.Text = "AVIONETA: ON"
    toggle.BackgroundColor3 = Color3.fromRGB(35,140,82)
end
toggle.Activated:Connect(function()
    if active then stopFlight() else startFlight() end
end)

UIS.InputBegan:Connect(function(input,processed)
    if processed then return end
    local key = input.KeyCode.Name
    if held[key] ~= nil then held[key] = true end
end)
UIS.InputEnded:Connect(function(input)
    local key = input.KeyCode.Name
    if held[key] ~= nil then held[key] = false end
end)
RunService.Heartbeat:Connect(function(dt)
    if not active then return end
    local seat, currentRoot = getVehicle()
    if not seat or currentRoot ~= root or not root or not root.Parent or not force or not align then
        stopFlight()
        return
    end

    -- Potencia y velocidad objetivo.
    local throttle = (held.W and 1 or 0) - (held.S and 1 or 0)
    speed = math.clamp(speed + throttle * THROTTLE_ACCEL * dt,0,MAX_SPEED)
    -- E/Q mandan el cabeceo mientras se mantienen; al soltar, el morro vuelve al nivel.
    local pitchInput = (held.E and 1 or 0) - (held.Q and 1 or 0)
    if pitchInput ~= 0 then
        pitch = math.clamp(pitch + pitchInput * PITCH_RATE * dt,-MAX_PITCH,MAX_PITCH)
    else
        local blend = math.clamp(PITCH_RETURN * dt,0,1)
        pitch = pitch + (0 - pitch) * blend
    end
    -- A/D inclinan las alas; el avión gira hacia el lado del alabeo.
    local turn = (held.D and 1 or 0) - (held.A and 1 or 0)
    local targetBank = -turn * BANK_MAX
    bank = bank + (targetBank - bank) * math.clamp(BANK_RATE * dt / math.max(BANK_RATE * dt,1),0,1)
    -- El giro continúa suavemente durante el alabeo y se reduce al nivelar.
    local yaw = -math.sin(bank) * YAW_RATE * dt
    if math.abs(yaw) > 0 then
        heading = CFrame.fromAxisAngle(Vector3.yAxis,yaw):VectorToWorldSpace(heading)
        heading = Vector3.new(heading.X,0,heading.Z)
        if heading.Magnitude > 0.001 then heading = heading.Unit end
    end
    local forward = (heading * math.cos(pitch) + Vector3.yAxis * math.sin(pitch)).Unit
    local base = CFrame.lookAt(root.Position,root.Position + forward,Vector3.yAxis)
    align.CFrame = base.Rotation * CFrame.Angles(0,0,bank)
    -- Empuje hacia delante, resistencia moderada y sustentación al alcanzar velocidad de despegue.
    local mass = root.AssemblyMass
    local currentVelocity = root.AssemblyLinearVelocity
    local forwardSpeed = math.max(currentVelocity:Dot(forward),0)
    local thrust = forward * (mass * THROTTLE_ACCEL * (held.W and 1 or (held.S and -0.35 or 0)))
    local drag = -currentVelocity * (mass * DRAG)
    local speedRatio = math.clamp(forwardSpeed / CRUISE_SPEED,0,1.8)
    local liftFactor = math.clamp(speedRatio * speedRatio, 0, 1.25)
    local liftMagnitude = mass * workspace.Gravity * LIFT_AT_CRUISE * liftFactor
    local lift = root.CFrame.UpVector * liftMagnitude
    force.Force = thrust + drag + lift
end)
player.CharacterRemoving:Connect(stopFlight)
