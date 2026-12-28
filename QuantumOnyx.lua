type Hooks = {
    OnStage: (Text: string) -> (),
    OnWait: (Left: number) -> (),
    OnUnlocked: (Provider: string, Expire: number, Elapsed: string) -> (),
    OnRejected: (Text: string) -> (),
}

local Directory = "https://raw.githubusercontent.com/flazhy/QuantumOnyx/refs/heads/main/Games"

local Config = {
    Discord = "https://discord.gg/quantumonyx",
    Folder = "Quantum Onyx Hub",
    KeyFile = "Quantum Onyx Hub/Key.json",
    KeyLinks = {
        Lootlabs = "https://flowauth.net/reward/e4072a6b4b6a6852588eda32f85b4c24",
        Linkvertise = "https://flowauth.net/reward/e4072a6b4b6a6852588eda32f85b4c24",
    },
    Luarmor = {
        KeyLength = 32,
        ScriptId = "0ae9fe4cf963e3a13d25eed0e2ce5940",
        Sdk = "https://sdkapi-public.luarmor.net/library.lua",
        Loader = "https://api.luarmor.net/files/v4/loaders/0ae9fe4cf963e3a13d25eed0e2ce5940.lua",
    },
    FlowAuth = {
        KeyLength = 28,
        Cooldown = 120,
        Timeout = 25,
        Loaders = {
            [994732206] = "https://flowauth.net/v1/loaders/364954c9514557e90c48740f45a072a5.lua",
        },
    },
    FreeScripts = {
        [994732206] = Directory .. "/BloxFruits.lua",
        [9186719164] = Directory .. "/SailorPiece.lua",
        [8191429227] = Directory .. "/CutTrees.lua",
    },
}

local Logos = {
    Quantum = "rbxassetid://118609780884886",
    Lootlabs = "rbxassetid://77966747286275",
    Linkvertise = "rbxassetid://95349302036454",
    ["Unlock premium"] = "rbxassetid://91060453625443",
    ["Play free version"] = "rbxassetid://96455029881340",
    ["Get a key"] = "rbxassetid://95358060640270",
    ["Join Discord"] = "rbxassetid://104637180786371",
    Close = "rbxassetid://99498012187507",
    Back = "rbxassetid://110003989359207",
    Shown = "rbxassetid://111977003244319",
    Hidden = "rbxassetid://121369439889623",
    Spark = "rbxassetid://84709326560966",
}

local LuarmorMessages = {
    sdk_unreachable = "Could not reach the key servers. Try again.",
    check_error = "Verification failed. Try again.",
    KEY_HWID_LOCKED = "This key is linked to another device. Reset its HWID.",
    KEY_EXPIRED = "This key has expired. Get a new one.",
    KEY_BANNED = "This key is banned.",
    KEY_INCORRECT = "Key not found. Check it and try again.",
    KEY_INVALID = "Key not found. Check it and try again.",
}

local Theme = {
    Base = Color3.fromRGB(12, 8, 22),
    Deep = Color3.fromRGB(26, 15, 50),
    Line = Color3.fromRGB(60, 46, 92),
    Accent = Color3.fromRGB(142, 72, 255),
    Text = Color3.fromRGB(246, 241, 235),
    Soft = Color3.fromRGB(200, 188, 224),
    Muted = Color3.fromRGB(150, 136, 182),
    Pass = Color3.fromRGB(92, 240, 170),
    Fail = Color3.fromRGB(255, 92, 72),
    Warn = Color3.fromRGB(255, 196, 84),
}

local Faces = {
    Menu = Font.new("rbxasset://fonts/families/Kanit.json", Enum.FontWeight.Medium, Enum.FontStyle.Italic),
    Body = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Medium),
    Mono = Font.new("rbxasset://fonts/families/RobotoMono.json", Enum.FontWeight.Medium),
}

local Layouts = {
    Tall = { Size = Vector2.new(420, 540), Edge = 440, Logo = Vector2.new(152, 102), LogoWidth = 212, Banner = Vector2.new(620, 198), Fade = 90, Body = Vector2.new(48, 198), Footer = Vector2.new(48, 494) },
    Wide = { Size = Vector2.new(640, 330), Edge = 610, Logo = Vector2.new(130, 136), LogoWidth = 192, Banner = Vector2.new(330, 340), Fade = 0, Body = Vector2.new(256, 22), Footer = Vector2.new(36, 272) },
}

local Services = setmetatable({}, {
    __index = function(self, Name: string)
        local Service = game:GetService(Name)
        rawset(self, Name, Service)
        return Service
    end,
})

local LocalPlayer = Services.Players.LocalPlayer

local KeyStore = {}

function KeyStore:Write(Data: { [string]: string })
    pcall(function()
        if not isfolder(Config.Folder) then makefolder(Config.Folder) end
        writefile(Config.KeyFile, Services.HttpService:JSONEncode(Data))
    end)
end

function KeyStore:Read(): string
    local Loaded, Data = pcall(function()
        return isfile(Config.KeyFile) and Services.HttpService:JSONDecode(readfile(Config.KeyFile))
    end)
    return Loaded and type(Data) == "table" and Data.key and (tostring(Data.key):gsub("%s+", "")) or ""
end

local function PresetKey(): string
    local Key = getgenv().Key
    return type(Key) == "string" and (Key:gsub("%s+", "")) or ""
end

local function GetHwid(): string
    local Loaded, Hwid = pcall(function()
        return (gethwid or get_hwid)()
    end)
    if not Loaded or not Hwid or tostring(Hwid) == "" then
        Loaded, Hwid = pcall(function()
            return Services.RbxAnalyticsService:GetClientId()
        end)
    end
    return Loaded and tostring(Hwid) or tostring(LocalPlayer.UserId)
end

local function Notify(Title: string, Text: string)
    pcall(function()
        Services.StarterGui:SetCore("SendNotification", { Title = Title, Text = Text, Duration = 5 })
    end)
end

local function FormatExpire(Expire: number): string
    if Expire <= 0 then return "Lifetime" end
    local Left = math.max(Expire - os.time(), 0)
    local Days, Hours, Minutes = Left // 86400, Left % 86400 // 3600, Left % 3600 // 60
    return Days > 0 and `{Days}d {Hours}h` or Hours > 0 and `{Hours}h {Minutes}m` or `{Minutes}m`
end

local Launcher = { Closed = false, Failed = false, Api = nil :: any, Queue = {} :: { () -> () } }

function Launcher:Listen()
    repeat
        task.wait(0.1)
        local Job = table.remove(self.Queue, 1)
        if Job then task.spawn(Job) end
    until self.Closed and #self.Queue == 0
end

function Launcher:Booting(): boolean
    local Began = getgenv().QuantumBoot
    return Began ~= nil and os.clock() - Began < 180
end

function Launcher:Ready(): boolean
    return getgenv().QO_API ~= nil and getgenv().QO_API ~= self.Api
end

function Launcher:Load(Url: string)
    table.insert(self.Queue, function()
        local Loaded, Reply = pcall(function()
            loadstring(game:HttpGet(Url))()
        end)
        if not Loaded then warn("[Quantum Onyx] " .. tostring(Reply)) end
    end)
end

local Auth = {}

function Auth:CheckLuarmor(Key: string): (boolean, any)
    local Loaded, Sdk = pcall(function()
        return loadstring(game:HttpGet(Config.Luarmor.Sdk))()
    end)
    if not Loaded or type(Sdk) ~= "table" then return false, "sdk_unreachable" end

    Sdk.script_id = Config.Luarmor.ScriptId
    local Checked, Reply = pcall(function()
        return Sdk.check_key(Key)
    end)
    if not Checked or type(Reply) ~= "table" then return false, "check_error" end
    if Reply.code ~= "KEY_VALID" then return false, Reply.code end

    local Data = Reply.data or {}
    local Expire = Data.auth_expire or 0
    if Expire > 0 and Expire <= os.time() then return false, "KEY_EXPIRED" end
    return true, Data
end

function Auth:LoadFlowAuth(Key: string): (boolean, string?, string?)
    local Fetched, Page = pcall(request, { Url = Config.FlowAuth.Loaders[game.GameId], Method = "GET" })
    local Chunk = Fetched and Page.StatusCode == 200 and loadstring(Page.Body)
    if not Chunk then return false, Fetched and Page.StatusCode == 429 and "rate_limited" or "unreachable" end

    local Env = getgenv()
    local Active, Api = Env.QuantumOnyxActive, Env.QO_API
    Launcher.Api = Api
    local Finished, Closed, Accepted, Reply = false, false, true, nil
    table.insert(Launcher.Queue, function()
        Env.QuantumBoot = os.clock()
        Accepted, Reply = pcall(Chunk, Key)
        Launcher.Failed = not Accepted
        Env.QuantumBoot = nil
        Finished = true
        if Closed and not Accepted then
            warn("[Quantum Onyx] " .. tostring(Reply))
            Notify("Script stopped", "It stopped while loading. Run it again.")
        end
    end)

    local Began = os.clock()
    repeat
        task.wait(0.1)
        local Started = Env.QuantumOnyxActive and (not Active or Env.QO_API ~= Api)
    until Finished or Started or os.clock() - Began >= Config.FlowAuth.Timeout
    Closed = Accepted
    if Accepted then return true end
    warn("[Quantum Onyx] " .. tostring(Reply))
    return false, tostring(Reply):match("%[FlowAuthError:([%w_]+)%]") or "load_failed", (tostring(Reply):gsub("^.*%[FlowAuthError:[%w_]+%]%s*", ""))
end

function Auth:ShareLuarmorKey(Key: string, Data: any)
    local Env = getgenv()
    Env.script_key = Key
    Env.key = Key
    Env.key_expire = Data.auth_expire or 0
    Env.key_note = Data.note or ""
    Env.key_executions = Data.total_executions or 0
    _G.script_key = Key
    shared.script_key = Key
    pcall(function()
        getrenv().script_key = Key
    end)
end

function Auth:Detect(Key: string): string?
    if Key:lower():find("quantumonyx", 1, true) then return "FlowAuth" end
    if Key:find("%W") then return nil end
    return #Key == Config.Luarmor.KeyLength and "Luarmor" or #Key == Config.FlowAuth.KeyLength and "FlowAuth" or nil
end

function Auth:ResolveLuarmor(Key: string, Hooks: Hooks, Began: number)
    local Valid, Reply = self:CheckLuarmor(Key)
    if not Valid then
        if Reply ~= "sdk_unreachable" and Reply ~= "check_error" then KeyStore:Write({}) end
        return Hooks.OnRejected(LuarmorMessages[Reply] or LuarmorMessages.KEY_INVALID)
    end

    KeyStore:Write({ key = Key })
    self:ShareLuarmorKey(Key, Reply)
    Hooks.OnUnlocked("Luarmor", Reply.auth_expire or 0, string.format("%.2fs", os.clock() - Began))
    Launcher:Load(Config.Luarmor.Loader)
end

function Auth:WaitTurn(Hooks: Hooks): boolean
    local Env = getgenv()
    while (Env.QuantumCooldown or 0) > os.time() do
        if Launcher.Closed then return false end
        Hooks.OnWait(Env.QuantumCooldown - os.time())
        task.wait(1)
    end
    return not Launcher.Closed
end

function Auth:ResolveFlowAuth(Key: string, Hooks: Hooks, Began: number)
    local Env = getgenv()
    if not Config.FlowAuth.Loaders[game.GameId] then return Hooks.OnRejected("This game has no premium version yet.") end
    if Env.QuantumRejected == Key then return Hooks.OnRejected(LuarmorMessages.KEY_INVALID) end

    local Accepted, Code, Detail
    for i = 1, 3 do
        if not self:WaitTurn(Hooks) then return end
        Hooks.OnStage("Checking your key...")
        Accepted, Code, Detail = self:LoadFlowAuth(Key)
        if Code ~= "rate_limited" then break end
        Env.QuantumCooldown = os.time() + Config.FlowAuth.Cooldown
    end

    if Accepted then
        KeyStore:Write({ key = Key })
        return Hooks.OnUnlocked("FlowAuth", 0, string.format("%.2fs", os.clock() - Began))
    end
    if Code == "rate_limited" then return Hooks.OnRejected("Too many attempts. Try again in a few minutes.") end
    if Code == "unreachable" then return Hooks.OnRejected(LuarmorMessages.sdk_unreachable) end
    if Code == "load_failed" then return Hooks.OnRejected("The script stopped while loading. Try again.") end

    if Code == "invalid_key" then Env.QuantumRejected = Key end
    KeyStore:Write({})
    Hooks.OnRejected(Code == "invalid_key" and LuarmorMessages.KEY_INVALID or Detail or LuarmorMessages.check_error)
end

function Auth:Resolve(Key: string, Hooks: Hooks)
    local Provider = self:Detect(Key)
    if not Provider then return Hooks.OnRejected("That doesn't look like a full key. Copy it again.") end

    if Provider == "Luarmor" then Hooks.OnStage("Checking your key...") end
    self["Resolve" .. Provider](self, Key, Hooks, os.clock())
end

local function Tween(Target: Instance, Time: number, Props: { [string]: any }, Style: Enum.EasingStyle?, Direction: Enum.EasingDirection?)
    Services.TweenService:Create(Target, TweenInfo.new(Time, Style or Enum.EasingStyle.Quint, Direction or Enum.EasingDirection.Out), Props):Play()
end

local function New(Class: string, Props: { [string]: any }, Children: { Instance }?): any
    local Object = Instance.new(Class)
    if Object:IsA("GuiObject") then Object.BorderSizePixel = 0 end
    for k, v in Props do
        if k ~= "Parent" then (Object :: any)[k] = v end
    end
    for _, v in Children or {} do
        v.Parent = Object
    end
    Object.Parent = Props.Parent
    return Object
end

local function Label(Text: string, Position: UDim2, Size: UDim2, TextSize: number, Color: Color3, FontFace: Font, Parent: Instance): TextLabel
    return New("TextLabel", {
        BackgroundTransparency = 1,
        FontFace = FontFace,
        Position = Position,
        Size = Size,
        Text = Text,
        TextColor3 = Color,
        TextSize = TextSize,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = Parent,
    })
end

local Pill = {}

function Pill:Build()
    self.Began = getgenv().QuantumBoot or os.clock()
    self.Gui = New("ScreenGui", { Name = "QuantumPill", DisplayOrder = 998, ResetOnSpawn = false })
    self.Lit = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.35, 0.35), NumberSequenceKeypoint.new(1, 0.8) })
    self.Flow = New("UIGradient", { Transparency = self.Lit })
    self.Stroke = New("UIStroke", { Color = Theme.Accent, Thickness = 1.5 }, { self.Flow })
    self.Haze = New("UIGradient", { Transparency = NumberSequence.new(0.72, 1) })
    self.Halo = New("UIStroke", { Color = Theme.Accent, Thickness = 4 }, { self.Haze })
    self.Box = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.06,
        Position = UDim2.new(0.5, 0, 0, -120),
        Size = UDim2.fromOffset(290, 52),
        Parent = self.Gui,
    }, { New("UICorner", { CornerRadius = UDim.new(0, 10) }), New("UIGradient", { Color = ColorSequence.new(Theme.Base, Theme.Deep) }), self.Stroke })
    New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = self.Box }, { New("UICorner", { CornerRadius = UDim.new(0, 10) }), self.Halo })
    New("ImageLabel", { BackgroundTransparency = 1, Image = Logos.Quantum, Position = UDim2.fromOffset(12, 9), ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromOffset(40, 30), Parent = self.Box })
    self.Title = Label("", UDim2.fromOffset(62, 7), UDim2.new(1, -108, 0, 18), 16, Theme.Text, Faces.Body, self.Box)
    self.Detail = Label("", UDim2.fromOffset(62, 25), UDim2.new(1, -74, 0, 15), 13, Theme.Muted, Faces.Body, self.Box)
    self.Clock = Label("0s", UDim2.new(1, -52, 0, 7), UDim2.fromOffset(40, 18), 13, Theme.Soft, Faces.Body, self.Box)
    self.Clock.TextXAlignment = Enum.TextXAlignment.Right
    local Line = New("Frame", { BackgroundColor3 = Theme.Line, BackgroundTransparency = 0.5, ClipsDescendants = true, Position = UDim2.new(0, 12, 1, -6), Size = UDim2.new(1, -24, 0, 2), Parent = self.Box })
    self.Fill = New("Frame", { BackgroundColor3 = Theme.Accent, Parent = Line })
    self.Sweep = Services.TweenService:Create(self.Fill, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1), { Position = UDim2.fromScale(1, 0) })
    self.Gui.Parent = getgenv().HIDEUI or gethui and gethui() or Services.CoreGui
    Tween(self.Box, 0.4, { Position = UDim2.new(0.5, 0, 0, 10) })
    for _, v in { self.Flow, self.Haze } do
        Services.TweenService:Create(v, TweenInfo.new(3, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 }):Play()
    end
    task.spawn(function(Gui: ScreenGui)
        while self.Gui == Gui do
            self.Clock.Text = `{math.floor(os.clock() - self.Began)}s`
            task.wait(0.5)
        end
    end, self.Gui)
end

function Pill:Show(Title: string, Detail: string, Color: Color3, Amount: number?)
    if not self.Gui then self:Build() end
    self.Title.Text = Title
    self.Detail.Text = Detail
    self.Clock.Visible = Amount == nil
    Tween(self.Stroke, 0.25, { Color = Color })
    Tween(self.Halo, 0.25, { Color = Color })
    self.Flow.Transparency = Amount == 1 and NumberSequence.new(0) or self.Lit
    Tween(self.Fill, 0.25, { BackgroundColor3 = Color })
    if Amount then
        self.Sweep:Cancel()
        self.Fill.Position = UDim2.new()
        Tween(self.Fill, 0.3, { Size = UDim2.fromScale(Amount, 1) })
    elseif self.Sweep.PlaybackState ~= Enum.PlaybackState.Playing then
        self.Fill.Position = UDim2.fromScale(-0.35, 0)
        self.Fill.Size = UDim2.fromScale(0.35, 1)
        self.Sweep:Play()
    end
end

function Pill:Hide()
    if not self.Gui then return end
    self.Sweep:Cancel()
    Tween(self.Box, 0.3, { Position = UDim2.new(0.5, 0, 0, -120) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
    task.delay(0.35, self.Gui.Destroy, self.Gui)
    self.Gui = nil
end

function Pill:Track(Delay: number)
    task.spawn(function()
        task.wait(Delay)
        local Tracked = Launcher:Booting()
        while Launcher:Booting() and not Launcher:Ready() do
            self:Show("Loading Quantum Onyx", "This can take up to a minute", Theme.Accent)
            task.wait(0.5)
        end
        if Tracked and Launcher:Ready() and not Launcher.Failed then
            self:Show("Quantum Onyx is ready", "You can use it now", Theme.Pass, 1)
            task.wait(1.5)
        end
        self:Hide()
    end)
end

local Interface = {}
Interface.__index = Interface

function Interface.new()
    local self = setmetatable({ Busy = false, Firsts = {}, Pages = {}, Rest = NumberSequence.new(0.7, 0) }, Interface)

    self.Gui = New("ScreenGui", {
        Name = "KL_" .. math.random(1e6),
        ClipToDeviceSafeArea = false,
        DisplayOrder = 999,
        IgnoreGuiInset = true,
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })
    self.Backdrop = New("Frame", {
        Active = true,
        BackgroundColor3 = Theme.Base,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(-200, -200),
        Size = UDim2.new(1, 400, 1, 400),
        Parent = self.Gui,
    })
    self.Stage = New("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundTransparency = 1,
        Parent = self.Gui,
    })
    self.Scale = New("UIScale", { Parent = self.Stage })

    self:BuildSlab()
    self.Logo = New("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Image = Logos.Quantum,
        ScaleType = Enum.ScaleType.Fit,
        Parent = self.Stage,
    })
    self.Body = New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(320, 282), Parent = self.Stage })
    self:BuildInput()
    self:BuildMenus()
    task.spawn(Services.ContentProvider.PreloadAsync, Services.ContentProvider, { self.Pages[2] })
    self.Unlock = self.Firsts[1]
    self:Select(self.Unlock, 1)
    self:BuildFooter()

    self.Gui.Parent = getgenv().HIDEUI or gethui and gethui() or Services.CoreGui
    self:Fit()
    self.Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() self:Fit() end)
    self.Stage.Position = self.Away
    Tween(self.Backdrop, 0.3, { BackgroundTransparency = 0.7 })
    Tween(self.Stage, 0.45, { Position = UDim2.fromScale(0, 0.5) })
    return self
end

function Interface:Fit()
    local Screen = self.Gui.AbsoluteSize
    local Layout = Screen.Y < 500 and Screen.X > Screen.Y and Layouts.Wide or Layouts.Tall
    local Scale = math.min(Screen.X / Layout.Size.X, Screen.Y / Layout.Size.Y, 1.6)

    self.Scale.Scale = Scale
    self.Away = UDim2.new(0, -(Layout.Edge + 130) * Scale, 0.5, 0)
    self.Stage.Size = UDim2.fromOffset(Layout.Size.X, Layout.Size.Y)
    self.Slab.Position = UDim2.fromOffset(Layout.Edge - 440, Layout.Size.Y / 2 - 94)
    self.Edge.Size = UDim2.fromOffset(4 / Scale, Screen.Y / Scale * 1.06)
    self:PlaceBanner(Layout, Screen.Y / Scale)
    self.Body.Position = UDim2.fromOffset(Layout.Body.X, Layout.Body.Y)
    self.Footer.Position = UDim2.fromOffset(Layout.Footer.X, Layout.Footer.Y)
    self.Logo.Position = UDim2.fromOffset(Layout.Logo.X, Layout.Logo.Y)
    self.Logo.Size = UDim2.fromOffset(Layout.LogoWidth, Layout.LogoWidth * 0.755)
end

function Interface:BuildSlab()
    self.Slab = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Color3.new(1, 1, 1),
        Rotation = 12,
        Size = UDim2.fromOffset(900, 1600),
        Parent = self.Stage,
    }, { New("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Theme.Base), ColorSequenceKeypoint.new(0.6, Theme.Base), ColorSequenceKeypoint.new(1, Theme.Deep) }) }) })
    New("Frame", {
        BackgroundColor3 = Theme.Base,
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.new(0, 70, 1, 0),
        Parent = self.Slab,
    }, { New("UIGradient", { Transparency = NumberSequence.new(0.45, 1) }) })

    self.BannerFade = New("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.6, 0.65), NumberSequenceKeypoint.new(1, 1) }) })
    self.Banner = New("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Image = `rbxthumb://type=GameThumbnail&id={game.PlaceId}&w=768&h=432`,
        ImageColor3 = Theme.Soft,
        Rotation = -12,
        ScaleType = Enum.ScaleType.Crop,
    }, { self.BannerFade })
    self.Clip = New("CanvasGroup", { AnchorPoint = Vector2.new(1, 0.5), BackgroundTransparency = 1, Parent = self.Slab }, { self.Banner })

    self.Edge = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Theme.Accent,
        BackgroundTransparency = 0.4,
        Position = UDim2.fromScale(1, 0.5),
        Parent = self.Slab,
    }, { New("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }) })
    self.Halo = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundColor3 = Theme.Accent,
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0.5, 0),
        Size = UDim2.new(0, 12, 1, 0),
        Parent = self.Edge,
    }, { New("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.8), NumberSequenceKeypoint.new(1, 1) }) }) })
    self.Spark = New("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundTransparency = 1,
        Image = Logos.Spark,
        ImageColor3 = Theme.Text,
        Size = UDim2.new(0, 10, 0.22, 0),
        Visible = false,
        Parent = self.Edge,
    })
    self.SparkMotion = Services.TweenService:Create(self.Spark, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1), { Position = UDim2.fromScale(0.5, -0.22) })
end

function Interface:PlaceBanner(Layout: any, Height: number)
    local Top = math.min((Layout.Size.Y - Height) / 2, 0)
    local Bottom = Layout.Fade == 0 and Layout.Size.Y - Top or Layout.Banner.Y
    local Offset = Vector2.new(Layout.Banner.X / 2 - 60 - Layout.Edge + 440, (Top + Bottom) / 2 - Layout.Size.Y / 2 + 94)
    local Cos, Sin = math.cos(math.rad(12)), math.sin(math.rad(12))
    local Center = Vector2.new(Offset.X * Cos + Offset.Y * Sin, Offset.Y * Cos - Offset.X * Sin)
    local Size = Vector2.new(Layout.Banner.X, Bottom - Top)

    self.BannerFade.Rotation = Layout.Fade
    self.Banner.Size = UDim2.fromOffset(Size.X, Size.Y)
    self.Banner.Position = UDim2.new(1, Center.X - 450, 0.5, 0)
    self.Clip.Position = UDim2.new(1, 0, 0.5, Center.Y)
    self.Clip.Size = UDim2.fromOffset(450 - Center.X + (Size.X * Cos + Size.Y * Sin) / 2, Size.X * Sin + Size.Y * Cos)
end

function Interface:Ignite(Color: Color3, Dim: number)
    Tween(self.Edge, 0.3, { BackgroundColor3 = Color, BackgroundTransparency = Dim * 0.4 })
    Tween(self.Halo, 0.3, { BackgroundColor3 = Color, BackgroundTransparency = Dim })
end

function Interface:BuildInput()
    local Field = New("Frame", { BackgroundColor3 = Theme.Line, BackgroundTransparency = 0.6, Size = UDim2.fromOffset(320, 40), Parent = self.Body }, { New("UICorner", { CornerRadius = UDim.new(0, 6) }) })
    self.Input = New("TextBox", {
        BackgroundTransparency = 1,
        ClearTextOnFocus = false,
        ClipsDescendants = true,
        FontFace = Faces.Mono,
        PlaceholderColor3 = Theme.Muted,
        PlaceholderText = "Paste your premium key",
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.fromOffset(270, 40),
        Text = KeyStore:Read(),
        TextColor3 = Theme.Text,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = Field,
    })
    self.Mask = Label("", UDim2.fromOffset(12, 0), UDim2.fromOffset(270, 40), 14, Theme.Text, Faces.Mono, Field)

    self.Flow = New("UIGradient", { Rotation = 90, Transparency = self.Rest })
    self.Stroke = New("UIStroke", { Color = Theme.Accent, Thickness = 1.5, Transparency = 1, Parent = Field }, { self.Flow })
    self.Motion = Services.TweenService:Create(self.Flow, TweenInfo.new(1.4, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 450 })

    self.Input.Focused:Connect(function() self:Glow(Theme.Accent, 0) end)
    self.Input.FocusLost:Connect(function(EnterPressed: boolean)
        self:Glow(Theme.Accent, 1)
        if EnterPressed then self:Submit() end
    end)

    local Toggle = New("TextButton", { BackgroundTransparency = 1, Position = UDim2.fromOffset(282, 2), Size = UDim2.fromOffset(36, 36), Text = "", Parent = Field })
    self.Eye = New("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        ImageColor3 = Theme.Soft,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(20, 20),
        Parent = Toggle,
    })
    Toggle.Activated:Connect(function() self:Reveal(not self.Shown) end)
    self.Input:GetPropertyChangedSignal("Text"):Connect(function()
        self:Reveal(self.Shown)
        self:Ignite(Theme.Accent, self.Input.Text == "" and 1 or 0.4)
    end)
    self:Reveal(false)
    self:Ignite(Theme.Accent, self.Input.Text == "" and 1 or 0.4)

    self.Status = Label("Enter a key for premium, or play free.", UDim2.fromOffset(0, 48), UDim2.fromOffset(320, 36), 15, Theme.Muted, Faces.Body, self.Body)
    self.Status.TextWrapped = true
    self.Status.TextYAlignment = Enum.TextYAlignment.Top
end

function Interface:Glow(Color: Color3, Transparency: number)
    self.Stroke.Color = Color
    Tween(self.Stroke, 0.2, { Transparency = Transparency })
end

function Interface:Reveal(Shown: boolean)
    self.Shown = Shown
    self.Eye.Image = Logos[Shown and "Shown" or "Hidden"]
    self.Input.TextTransparency = (Shown or self.Input.Text == "") and 0 or 1
    self.Mask.Text = Shown and "" or string.rep("•", math.min(#self.Input.Text, 30))
end

function Interface:Select(Title: TextLabel, Order: number)
    if self.Active == Title then return end
    if self.Active then self.Active.TextColor3 = Theme.Soft end
    self.Active = Title
    Title.TextColor3 = Theme.Text
    Tween(self.Cursor, 0.18, { Position = UDim2.fromOffset(0, 92 + (Order - 1) * 38) })
end

function Interface:Entry(Page: Frame, Order: number, Text: string, Callback: () -> ()): TextLabel
    local Button = New("TextButton", {
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, (Order - 1) * 38),
        Size = UDim2.fromOffset(320, 36),
        Text = "",
        Parent = Page,
    })
    New("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Image = Logos[Text],
        Position = UDim2.fromOffset(24, 18),
        ScaleType = Enum.ScaleType.Fit,
        Size = UDim2.fromOffset(22, 22),
        Parent = Button,
    })
    local Title = Label(Text, UDim2.fromOffset(46, 0), UDim2.new(1, -46, 1, 0), 20, Theme.Soft, Faces.Menu, Button)

    Button.MouseEnter:Connect(function() self:Select(Title, Order) end)
    Button.Activated:Connect(Callback)
    return Title
end

function Interface:BuildMenus()
    local function CopyLink(Name: string, Link: string)
        setclipboard(Link)
        self:Say(`{Name} link copied. Paste it in your browser.`, Theme.Text)
    end

    self.Cursor = New("Frame", {
        BackgroundColor3 = Theme.Accent,
        Position = UDim2.fromOffset(0, 92),
        Size = UDim2.fromOffset(320, 36),
        Parent = self.Body,
    }, {
        New("UICorner", { CornerRadius = UDim.new(0, 6) }),
        New("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.2), NumberSequenceKeypoint.new(1, 1) }) }),
    })

    for i, v in {
        {
            { "Unlock premium", function() self:Submit() end },
            { "Play free version", function() self:LaunchFree() end },
            { "Get a key", function() self:Open(2) end },
            { "Join Discord", function() CopyLink("Discord", Config.Discord) end },
            { "Close", function() self:Close() end },
        },
        {
            { "Lootlabs", function() CopyLink("Lootlabs", Config.KeyLinks.Lootlabs) end },
            { "Linkvertise", function() CopyLink("Linkvertise", Config.KeyLinks.Linkvertise) end },
            { "Back", function() self:Open(1) end },
        },
    } do
        self.Pages[i] = New("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 92),
            Size = UDim2.fromOffset(320, #v * 38),
            Visible = i == 1,
            ZIndex = 2,
            Parent = self.Body,
        })
        for k, e in v do
            local Title = self:Entry(self.Pages[i], k, e[1], e[2])
            if k == 1 then self.Firsts[i] = Title end
        end
    end
end

function Interface:BuildFooter()
    self.Footer = New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(210, 32), Parent = self.Stage })
    local Avatar = New("ImageLabel", { BackgroundColor3 = Theme.Line, Size = UDim2.fromOffset(32, 32), Parent = self.Footer }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
    Label(LocalPlayer.DisplayName, UDim2.fromOffset(42, 0), UDim2.fromOffset(168, 17), 15, Theme.Text, Faces.Body, self.Footer)
    Label(`HWID {GetHwid():sub(1, 8)}`, UDim2.fromOffset(42, 17), UDim2.fromOffset(168, 15), 12, Theme.Muted, Faces.Body, self.Footer)

    task.spawn(pcall, function()
        Avatar.Image = Services.Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
    end)
end

function Interface:Open(Page: number)
    for i, v in self.Pages do
        v.Visible = i == Page
    end
    self.Cursor.BackgroundTransparency = Page == 1 and 0 or 0.7
    self:Select(self.Firsts[Page], 1)
    self.Pages[Page].Position = UDim2.fromOffset(Page == 1 and -14 or 14, 92)
    Tween(self.Pages[Page], 0.2, { Position = UDim2.fromOffset(0, 92) })
end

function Interface:Say(Text: string, Color: Color3?)
    self.Status.Text = Text
    self.Status.TextColor3 = Color or Theme.Muted
end

function Interface:Finish(Color: Color3)
    self.Motion:Cancel()
    self.SparkMotion:Cancel()
    self.Flow.Rotation = 90
    self.Flow.Transparency = self.Rest
    self.Spark.Visible = false
    self:Ignite(Color, 0)
    self:Glow(Color, 0)
end

function Interface:Close()
    Launcher.Closed = true
    Tween(self.Backdrop, 0.3, { BackgroundTransparency = 1 })
    Tween(self.Stage, 0.3, { Position = self.Away }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    task.delay(0.35, self.Gui.Destroy, self.Gui)
end

function Interface:LaunchFree()
    if self.Busy then return end
    local Url = Config.FreeScripts[game.GameId]
    if not Url then return self:Say("This game has no free version yet.", Theme.Warn) end
    self.Busy = true
    self:Close()
    Launcher:Load(Url)
end

function Interface:Submit()
    local Key = self.Input.Text:gsub("%s+", "")
    if self.Busy then return end
    if Key == "" then return self:Say("Paste a key first.", Theme.Warn) end

    self.Busy = true
    self.Unlock.Text = "Checking key..."

    Auth:Resolve(Key, {
        OnWait = function(Left)
            self:Finish(Theme.Warn)
            self.Unlock.Text = "Waiting..."
            self:Say(`Too many attempts. Retrying by itself in {Left}s.`, Theme.Warn)
        end,
        OnStage = function(Text)
            self.Unlock.Text = "Checking key..."
            self.Flow.Transparency = NumberSequence.new(1, 0)
            self:Glow(Theme.Accent, 0)
            self.Motion:Play()
            self.Spark.Position = UDim2.fromScale(0.5, 1)
            self.Spark.Visible = true
            self.SparkMotion:Play()
            self:Ignite(Theme.Accent, 0)
            self:Say(Text, Theme.Text)
        end,
        OnUnlocked = function(Provider, Expire, Elapsed)
            self:Finish(Theme.Pass)
            self.Unlock.Text = "Unlocked"
            self:Say(`Key verified in {Elapsed}. Loading...`, Theme.Pass)
            Notify("Key verified", Provider == "Luarmor" and `Expires: {FormatExpire(Expire)}` or "Premium unlocked")
            task.wait(0.6)
            self:Close()
            Pill:Track(0)
        end,
        OnRejected = function(Text)
            self.Busy = false
            self.Unlock.Text = "Unlock premium"
            self:Finish(Theme.Fail)
            self:Say(Text, Theme.Fail)
            Notify("Could not unlock", Text)
        end,
    })
end

if Launcher:Booting() then return Notify("Already loading", "The script is still starting. No need to run it again.") end

local Preset = PresetKey()
local SavedKey = Preset ~= "" and Preset or KeyStore:Read()
if SavedKey == "" then
    Interface.new()
else
    task.spawn(Auth.Resolve, Auth, SavedKey, {
        OnStage = function()
            Pill:Show("Checking your key", "Usually takes about 10 seconds", Theme.Accent)
        end,
        OnWait = function(Left)
            Pill:Show("Too many attempts", `Trying again by itself in {Left}s`, Theme.Warn, Left / Config.FlowAuth.Cooldown)
        end,
        OnUnlocked = function(_, _, Elapsed)
            Launcher.Closed = true
            Pill:Show("Key verified", "Starting Quantum Onyx", Theme.Pass, 1)
            Pill:Track(1)
            Notify("Welcome back", `Signed in after {Elapsed}.`)
        end,
        OnRejected = function(Text)
            if Preset ~= "" then Notify("Could not unlock", Text) end
            Pill:Hide()
            Interface.new()
        end,
    })
end

Launcher:Listen()
