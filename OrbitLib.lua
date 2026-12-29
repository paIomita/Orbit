-- Orbit UI library
local Orbit = {}

function Orbit:CreateWindow(config)
config = config or {}
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local WIDTH, HEIGHT = 720, 432
local BASE = Color3.fromRGB(5, 5, 6)
local DISTANCE = 8
local player = Players.LocalPlayer
local env = getgenv and getgenv() or _G
if env.OrbitCleanup then pcall(env.OrbitCleanup) end
local scriptStart = os.clock()
local QUALITY = 2 -- canvas resolution, matched to the panel's on-screen size every frame
local LOGO_FALLBACK = 91526257992699 -- used if your executor cannot load the built-in logo
-- Solar icons, asset IDs from github.com/Footagesus/Icons
local ICONS = { home = 113192541185690, gather = 72725988750510, combat = 71617062045171, quests = 110145863290341,
	settings = 81515674479977, debug = 71092918964995, chevron = 72436148617777,
	webhook = 104436508665228,
	console = 111042135639244 }
local WHITE, GREY = Color3.new(1, 1, 1), Color3.fromRGB(140, 140, 145)

local part = Instance.new("Part")
part.Name, part.Anchored, part.Transparency = "GridPanel", true, 1
part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, true, false
part.Parent = workspace

local gui = Instance.new("SurfaceGui")
gui.Name, gui.Adornee, gui.Face = "GridPanel", part, Enum.NormalId.Front
gui.SizingMode, gui.CanvasSize = Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(WIDTH, HEIGHT) * QUALITY
gui.AlwaysOnTop, gui.LightInfluence, gui.ResetOnSpawn = true, 0, false
gui.ZIndexBehavior, gui.Active = Enum.ZIndexBehavior.Sibling, true
gui.Parent = playerGui

local function make(class, props, parent)
	local o = Instance.new(class)
	if o:IsA("GuiObject") then o.BorderSizePixel, o.ZIndex, o.BackgroundTransparency = 0, 2, 1 end
	if o:IsA("TextButton") then o.AutoButtonColor = false end
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function box(parent, x, y, w, h, color, transparency, radius)
	local f = make("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color or WHITE, BackgroundTransparency = transparency or 0 }, parent)
	if radius then make("UICorner", { CornerRadius = UDim.new(0, radius) }, f) end
	return f
end
local function text(parent, str, x, y, w, h, size, color, font, align)
	return make("TextLabel", { Text = str, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		TextSize = size, TextColor3 = color or WHITE, Font = font or Enum.Font.BuilderSans,
		TextXAlignment = align or Enum.TextXAlignment.Left }, parent)
end
local function button(parent, str, x, y, w, h)
	local b = make("TextButton", { Text = str, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		TextSize = 16, TextColor3 = GREY, Font = Enum.Font.BuilderSans, BackgroundColor3 = WHITE }, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, b)
	return b
end

local function tween(object, goal, duration)
	TweenService:Create(object, TweenInfo.new(duration or 0.2, Enum.EasingStyle.Quint), goal):Play()
end
local function icon(parent, name, x, y, size, color)
	return make("ImageLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size),
		Image = "rbxassetid://" .. ICONS[name], ImageColor3 = color }, parent)
end

local root = box(gui, 0, 0, WIDTH, HEIGHT, WHITE, 1)
local rootScale = make("UIScale", { Scale = QUALITY }, root)

-- solid background, faint arcs and a soft glow, all kept off the sidebar
-- a CanvasGroup clips to its rounded corners, so nothing leaks past them
local background = make("CanvasGroup", { Size = UDim2.fromOffset(WIDTH, HEIGHT), BackgroundColor3 = BASE,
	BackgroundTransparency = 0, GroupTransparency = 0.06, ZIndex = 0 }, root)
make("UICorner", { CornerRadius = UDim.new(0, 14) }, background)
local content = box(background, 161, 0, WIDTH - 161, HEIGHT, WHITE, 1)
content.ClipsDescendants = true
for i, radius in ipairs({ 420, 500, 590 }) do
	local arc = box(content, 560 - radius, 520 - radius, radius * 2, radius * 2, WHITE, 1, radius)
	make("UIStroke", { Color = WHITE, Transparency = 0.97 + i * 0.006, Thickness = 2 }, arc)
end
local glow = box(content, 0, 0, 0, 0, WHITE, 1)
glow.ZIndex = 3
for i = 1, 10 do
	local layer = box(glow, 0, 0, i * 28, i * 28, WHITE, 0.996, i * 14)
	layer.AnchorPoint = Vector2.new(0.5, 0.5)
end
local glowAt = Vector2.new(280, 216)

-- sidebar
local outline = box(root, 1, 1, WIDTH - 2, HEIGHT - 2, WHITE, 1, 13)
make("UIStroke", { Color = WHITE, Transparency = 0.9, Thickness = 1.5 }, outline)
box(root, 160, 0, 2, HEIGHT, WHITE, 0.93)
-- shimmering title, spaced out and centred over the buttons
local SHIMMER_TIME, SHIMMER_PAUSE = 1.8, 0.3
local BASE_LETTER, SHINE_LETTER = Color3.fromRGB(150, 150, 155), Color3.fromRGB(235, 235, 240)
local titleRow = box(root, 14, 16, 132, 32, WHITE, 1) -- same x and width as the buttons
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder,
	HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center,
	Padding = UDim.new(0, 2) }, titleRow)

-- the logo is stored in the script, so it needs no upload
local LOGO_PNG = "\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\096\000\000\000\096\008\004\000\000\000\072\145\191\179\000\000\012\177\073\068\065\084\120\218\237\156\127\072\149\089\026\199\079\187\251\207\254\149\216\042\074\109\082\020\074\082\040\185\198\068\146\036\133\145\036\073\161\091\020\133\081\020\069\226\144\036\181\013\069\145\036\059\076\204\080\020\019\019\073\067\081\020\019\013\197\068\146\020\069\161\020\043\133\075\161\040\133\082\036\073\161\020\019\159\253\227\125\238\185\231\188\239\121\239\015\189\090\011\115\207\031\158\115\222\031\247\060\231\060\063\190\207\015\239\036\212\255\247\231\079\234\015\002\156\159\108\053\079\122\075\084\189\244\138\212\180\047\159\128\034\249\251\055\117\077\189\083\233\074\169\167\042\075\161\022\043\165\254\172\254\165\046\043\165\050\213\092\149\145\178\111\036\149\045\141\143\160\071\176\081\247\034\179\159\120\137\034\151\006\026\082\243\157\169\037\064\001\189\210\187\011\164\233\217\043\040\038\163\056\166\073\233\228\026\138\057\044\255\114\008\200\225\019\247\165\223\006\020\074\127\196\058\149\072\127\149\244\086\112\159\140\047\131\128\116\022\160\080\044\005\032\211\088\242\084\233\159\005\010\164\127\081\147\114\155\023\040\102\232\187\062\043\011\041\190\006\246\025\187\252\065\095\249\017\168\149\126\006\112\073\250\251\132\148\006\054\125\094\002\050\104\101\054\233\050\202\070\081\077\163\140\166\210\003\212\056\088\073\049\164\251\080\250\121\008\152\207\030\020\138\074\025\231\113\015\088\105\220\177\001\152\165\117\149\185\252\098\096\191\244\135\185\131\162\128\041\019\077\064\185\094\130\215\074\185\073\174\244\167\209\206\042\235\094\115\249\246\089\192\045\020\083\056\205\236\207\039\003\102\155\202\077\224\149\022\092\197\101\089\164\107\249\149\192\050\020\138\189\116\127\009\004\228\002\031\088\172\199\107\000\088\163\199\249\000\006\187\068\137\169\001\148\150\166\113\037\160\142\003\049\174\206\176\070\207\120\106\140\118\091\026\202\091\126\150\113\078\222\219\051\198\151\128\105\012\114\040\129\187\158\242\209\154\153\194\032\112\218\152\249\000\124\101\016\211\134\066\177\137\027\019\199\066\249\156\048\128\068\084\063\061\001\096\157\049\215\004\032\070\047\098\019\096\161\030\119\130\236\124\177\037\238\227\074\064\021\048\196\055\076\055\230\042\248\029\024\018\193\244\218\090\000\190\055\102\170\001\200\209\227\163\192\014\233\239\016\089\072\159\136\019\008\234\238\109\180\051\199\024\087\002\208\110\221\121\031\120\100\140\015\001\103\002\098\221\024\078\194\104\236\237\127\232\073\250\041\111\159\251\044\130\118\001\088\240\225\002\208\162\071\027\129\010\020\138\099\052\167\142\128\057\180\177\211\073\088\172\167\078\242\202\090\188\066\209\238\147\152\033\224\160\161\193\208\214\224\012\207\199\151\133\046\248\172\107\242\109\037\000\229\006\067\218\022\250\174\147\073\083\070\192\117\154\152\233\131\214\037\073\060\255\000\120\203\100\107\247\163\038\174\080\088\169\140\252\137\177\196\219\120\237\060\145\002\094\059\032\066\003\000\245\198\204\242\016\011\093\172\001\248\056\017\144\070\003\067\000\244\179\222\119\205\083\159\080\231\155\159\011\116\089\051\063\000\035\198\184\013\068\122\010\093\108\154\074\002\138\129\062\237\178\068\218\076\078\003\240\142\021\033\126\156\009\254\000\206\026\051\103\012\171\240\205\120\019\224\110\103\128\171\062\009\041\165\218\113\231\065\159\032\043\046\001\223\026\172\212\138\050\076\222\040\009\152\193\042\190\227\149\181\079\201\180\101\012\003\175\125\179\139\000\184\099\205\117\131\129\180\154\128\025\040\150\178\100\044\004\220\018\094\126\019\096\149\072\139\165\125\118\201\211\027\172\217\044\186\192\231\078\230\001\024\146\180\016\056\041\014\209\165\177\016\176\136\226\080\204\217\040\218\039\203\121\110\151\033\128\140\020\138\171\000\236\181\230\246\131\022\093\133\098\054\048\044\253\035\182\249\075\021\167\111\004\224\189\015\206\121\109\139\236\251\085\063\255\114\004\044\240\016\137\046\121\134\203\212\084\166\081\059\055\030\004\076\183\092\248\040\191\119\202\226\183\057\159\218\067\171\111\230\004\000\085\001\008\024\025\173\182\144\235\056\106\161\233\220\149\165\159\014\236\123\094\200\051\235\000\124\046\204\049\096\208\242\219\238\161\072\099\109\114\004\180\008\255\038\078\064\033\112\131\162\016\118\170\113\136\190\247\041\048\230\038\051\104\132\191\108\175\249\070\114\004\028\229\010\135\227\160\155\124\142\002\015\066\175\207\230\023\089\100\173\129\122\060\175\237\109\192\107\139\072\149\105\047\222\130\132\091\102\069\153\042\021\174\228\126\250\100\105\031\180\213\012\134\027\061\061\063\055\160\213\222\001\240\181\053\155\077\063\240\198\194\159\159\128\069\058\174\058\060\086\002\166\081\035\032\218\251\156\103\105\168\255\224\125\118\056\221\208\160\010\245\248\030\203\231\152\110\121\205\025\230\105\037\191\244\179\198\178\223\115\042\160\215\131\109\127\064\140\189\128\174\139\172\013\016\096\196\245\000\006\024\241\036\033\195\139\253\185\191\178\157\039\220\161\221\169\252\186\025\228\071\170\201\030\229\217\229\113\019\128\143\001\197\091\046\068\217\166\178\021\232\055\198\143\128\108\020\051\189\120\172\219\061\255\093\094\117\048\197\202\117\167\188\183\077\071\078\035\109\137\092\177\005\185\012\128\195\198\204\111\026\238\149\115\044\085\118\160\156\022\224\077\066\009\040\191\184\070\221\073\002\158\246\067\000\203\106\060\054\112\212\093\143\253\198\182\244\243\090\026\134\003\162\024\245\195\210\098\188\097\071\136\044\120\050\114\052\064\254\106\003\220\165\064\141\062\097\128\111\152\023\114\245\043\209\252\091\066\034\215\039\100\241\235\157\218\169\207\002\133\165\000\134\097\212\126\066\216\210\042\056\072\147\227\184\019\107\171\105\151\197\245\178\206\103\182\204\253\124\025\048\142\017\139\092\238\208\124\209\241\176\140\074\195\009\232\145\023\037\187\244\074\205\084\118\090\035\216\022\234\140\077\116\241\031\028\192\175\080\016\085\116\230\185\184\252\105\028\079\061\152\219\005\156\100\190\243\218\230\024\094\220\114\033\123\159\111\222\099\194\175\140\153\087\218\083\216\196\173\137\240\137\189\092\112\103\140\019\141\248\011\123\002\225\025\172\072\105\036\187\054\087\051\097\077\148\128\068\083\205\105\020\177\087\034\150\137\177\084\135\198\065\011\003\087\039\115\092\174\110\113\218\133\017\203\094\044\003\049\098\145\104\160\033\196\094\224\099\110\232\066\178\120\105\064\136\095\019\088\250\002\250\181\052\172\112\202\128\119\042\131\001\020\085\192\096\000\137\122\011\238\211\163\090\032\031\069\122\084\111\180\129\237\239\251\028\061\024\228\010\141\148\037\150\187\098\053\112\131\050\231\041\030\014\117\050\231\009\178\221\235\016\228\195\150\233\219\129\098\009\037\019\035\003\209\086\035\142\063\108\117\156\137\119\237\223\078\065\206\179\192\157\103\005\142\083\052\113\075\047\019\104\000\231\003\010\212\059\047\032\144\007\240\004\252\091\099\230\091\160\073\088\173\119\180\090\040\151\013\180\048\236\067\042\225\161\172\136\127\220\225\100\169\003\033\090\200\051\106\047\044\220\251\204\016\120\216\238\039\096\078\018\134\010\224\177\035\136\098\163\251\046\185\179\075\163\024\155\227\111\203\245\234\128\027\052\000\096\085\019\021\003\048\095\042\143\030\120\206\190\010\132\086\091\099\046\169\148\001\078\179\041\206\206\023\136\087\229\237\250\202\152\208\250\097\000\075\229\242\220\129\078\207\089\126\193\037\064\049\141\108\255\097\031\244\133\253\146\107\051\105\208\032\004\090\066\162\120\101\060\146\059\014\056\162\025\061\014\139\092\234\003\226\215\197\067\171\099\106\170\170\085\014\241\066\047\188\147\205\033\016\186\144\075\218\165\153\239\128\019\030\022\218\239\011\191\119\002\175\013\083\219\039\203\159\199\197\212\064\137\045\154\207\235\067\101\162\128\115\114\215\107\231\025\215\133\056\053\039\124\126\218\116\003\144\244\082\025\037\160\057\132\083\253\230\172\140\221\092\099\208\218\167\044\170\227\064\145\030\241\130\235\156\049\060\239\084\062\233\106\035\059\249\100\098\161\122\224\153\102\163\123\126\040\129\207\251\143\182\107\248\063\061\086\252\050\094\219\029\080\145\145\196\211\071\137\066\204\113\122\106\102\082\124\050\253\134\108\156\141\212\179\152\049\224\006\110\242\081\215\026\154\237\039\070\104\227\036\091\041\073\000\246\085\112\147\079\009\000\142\214\128\203\030\173\099\129\094\011\200\053\090\155\123\025\072\035\151\130\084\194\233\012\106\184\174\079\104\196\153\037\240\035\206\032\200\251\014\128\110\075\077\023\251\108\116\175\212\068\126\079\022\074\177\032\228\120\019\111\181\244\026\204\117\058\020\018\102\113\132\145\080\049\159\193\111\194\078\179\172\103\058\129\151\122\059\102\000\159\164\170\171\201\147\129\108\136\227\252\197\107\087\128\030\142\024\005\052\193\096\086\212\176\185\170\225\086\241\030\128\115\190\108\188\007\227\086\024\249\004\184\038\136\096\192\116\234\115\156\095\155\077\014\185\020\177\140\117\052\196\001\013\225\056\232\134\094\250\017\071\105\107\022\167\228\234\110\103\200\166\222\087\036\085\163\093\155\217\241\195\042\119\045\189\083\055\170\004\171\167\249\119\057\069\122\019\035\000\060\241\249\106\233\178\243\135\125\069\082\047\140\068\200\130\008\196\139\157\080\093\067\037\229\020\147\147\160\019\227\215\038\183\066\010\089\163\096\098\095\128\217\030\006\022\239\197\076\055\026\153\252\034\084\228\108\038\218\161\089\172\019\181\151\003\186\191\066\114\005\245\022\042\125\037\181\239\094\123\001\076\067\241\115\228\233\177\033\160\173\033\065\043\183\117\184\167\113\208\226\192\213\038\177\198\085\150\141\126\004\244\107\237\095\005\116\072\130\163\222\157\031\216\078\027\155\227\000\229\011\060\053\036\035\062\000\201\164\158\087\114\119\171\195\161\089\034\062\195\029\235\068\114\132\149\162\145\187\014\207\129\065\241\171\009\047\092\225\165\045\049\035\209\158\153\106\227\008\203\227\020\204\175\048\012\091\139\149\190\139\200\216\025\167\047\086\040\091\020\013\047\238\005\186\069\014\187\184\032\046\141\010\207\015\140\141\207\087\114\081\047\188\155\093\014\240\049\069\199\037\126\243\185\051\149\188\007\222\025\161\022\111\203\214\010\211\122\021\143\107\131\039\080\018\115\223\019\075\246\213\107\183\029\134\104\014\137\090\151\107\210\086\251\130\092\007\196\155\040\048\164\108\064\215\072\040\014\203\255\031\028\099\090\144\128\041\188\228\247\024\113\033\021\098\234\202\105\230\177\033\019\079\216\019\199\221\172\229\173\243\031\029\118\003\045\250\255\062\020\005\116\003\183\133\031\114\121\205\123\178\081\252\098\071\174\205\087\124\031\039\226\150\101\233\156\229\198\178\159\210\236\140\055\068\180\071\078\012\017\207\213\039\096\070\136\122\129\135\218\250\159\002\142\163\072\231\177\063\073\030\175\054\200\255\049\249\184\153\234\152\117\254\139\164\086\139\016\205\086\203\128\175\062\203\011\125\141\000\119\116\225\120\021\048\192\044\020\203\233\015\122\033\241\171\080\246\209\200\094\234\168\165\202\017\158\117\005\014\087\104\247\017\122\168\119\000\235\026\137\059\060\247\193\072\175\122\229\146\021\009\250\073\064\204\026\250\201\103\153\095\037\248\015\116\237\024\069\057\091\047\124\095\032\019\233\229\008\186\037\164\187\211\151\142\186\231\203\139\102\249\244\098\033\138\157\065\196\027\132\198\239\018\112\069\098\181\165\161\025\228\018\169\104\220\238\059\177\067\066\114\133\097\065\062\114\221\000\213\103\037\018\186\044\145\162\191\082\071\228\210\115\057\015\240\003\215\232\160\031\184\048\042\159\173\042\016\185\243\098\209\199\013\237\179\157\017\224\059\009\204\212\139\007\176\128\171\110\029\153\076\177\025\018\091\232\226\215\081\128\107\187\173\017\060\122\219\000\011\217\156\180\236\242\122\222\242\156\060\020\141\092\012\251\007\173\212\098\205\052\086\198\080\153\017\041\232\018\139\081\109\021\227\116\002\189\250\140\210\232\098\136\053\040\242\121\200\001\150\134\037\115\199\190\232\044\022\211\192\047\082\179\107\131\097\027\233\031\101\088\162\165\213\014\249\184\108\177\110\166\068\137\022\115\151\018\086\135\007\113\226\103\029\047\196\204\022\231\232\040\196\045\026\157\106\054\139\045\060\144\187\046\038\101\235\167\138\045\218\031\082\243\155\016\001\037\116\048\016\083\255\207\010\157\175\227\190\014\195\215\153\248\037\129\182\135\062\242\080\108\230\068\236\160\255\248\248\093\105\178\240\071\236\241\089\131\162\004\130\003\007\120\201\057\210\089\192\185\248\181\002\241\094\086\074\131\003\201\219\181\091\037\108\227\148\228\028\043\180\235\152\233\051\145\181\180\089\229\026\017\199\254\137\046\036\083\204\226\071\250\056\079\054\138\099\156\073\032\225\018\151\128\233\092\100\128\159\066\174\070\225\115\063\215\217\071\153\211\151\248\065\234\143\110\088\194\187\150\054\224\133\118\235\043\185\077\015\205\100\162\216\200\245\088\124\159\060\011\101\134\230\202\074\019\168\220\058\204\238\000\227\116\048\072\147\150\159\035\060\227\161\001\178\243\018\103\215\137\142\074\040\007\120\158\066\179\245\207\037\229\201\188\105\210\024\127\217\227\148\154\165\254\174\254\169\218\083\242\019\011\147\213\114\245\015\213\161\126\078\252\145\191\140\241\043\095\168\143\234\170\122\155\196\019\243\085\149\090\162\054\170\255\058\174\173\084\127\085\095\127\206\223\149\240\066\081\183\024\008\068\220\162\153\160\231\156\008\173\049\029\069\155\148\242\031\135\201\084\213\170\083\117\170\055\019\243\219\042\147\254\248\117\155\207\252\249\031\059\170\238\118\243\021\031\026\000\000\000\000\073\069\078\068\174\066\096\130"
local logoImage = "rbxassetid://" .. LOGO_FALLBACK
pcall(function()
	writefile("orbit_logo.png", LOGO_PNG)
	logoImage = (getcustomasset or getsynasset)("orbit_logo.png")
end)
local logoHolder = box(titleRow, 0, 0, 37, 30, WHITE, 1) -- extra width leaves a gap before the text
make("ImageLabel", { Size = UDim2.fromOffset(30, 30), Image = logoImage }, logoHolder)

local letters = {}
for i, character in ipairs((config.Title or "ORBIT"):sub(1, 5):split("")) do
	letters[i] = text(titleRow, character, 0, 0, 0, 32, 24, BASE_LETTER, Enum.Font.BuilderSansMedium)
	letters[i].AutomaticSize, letters[i].LayoutOrder = Enum.AutomaticSize.X, i
end
local function updateShimmer()
	local gap = SHIMMER_TIME / #letters
	local now = os.clock() % (SHIMMER_TIME + gap * (#letters - 1) + SHIMMER_PAUSE)
	for i, letter in ipairs(letters) do
		local progress = math.clamp((now - (i - 1) * gap) / SHIMMER_TIME, 0, 1)
		letter.TextColor3 = BASE_LETTER:Lerp(SHINE_LETTER, math.sin(progress * math.pi) ^ 2)
	end
end

box(root, 14, 388, 132, 2, WHITE, 0.93)
-- footer: letters that change slide up and out while the new ones slide in from below
local setFooter, makeSwapper
do
	local TextService = game:GetService("TextService")
	local function width(str)
		return TextService:GetTextSize(str, 56, Enum.Font.BuilderSans, Vector2.new(4000, 100)).X / 4
	end
	local function move(label, goal, delayFor)
		TweenService:Create(label, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delayFor),
			goal):Play()
	end
	local function leave(label, delayFor)
		move(label, { Position = UDim2.fromOffset(label.Position.X.Offset, -10), TextTransparency = 1 }, delayFor)
		task.delay(delayFor + 0.25, function() label:Destroy() end)
	end
	function makeSwapper(parent, x0, y0, w, textSize, color, limit)
	local holder = make("CanvasGroup", { Position = UDim2.fromOffset(x0, y0), Size = UDim2.fromOffset(w, 20) }, parent)
	local slots = {}
	return function(prefixText, name)
		local characters = {}
		for character in name:gmatch(utf8.charpattern) do table.insert(characters, character) end
		if #characters > limit then
			characters = { table.unpack(characters, 1, limit - 1) }
			table.insert(characters, "…")
		end
		local full = prefixText .. table.concat(characters)
		local letters = {}
		for character in full:gmatch(utf8.charpattern) do table.insert(letters, character) end
		local x, prefix, changed = w / 2 - width(full) * textSize / 14 / 2, "", 0
		for i = 1, math.max(#letters, #slots) do
			local character, old = letters[i], slots[i]
			local at = x + width(prefix) * textSize / 14
			if character and old and old.Text == character then
				move(old, { Position = UDim2.fromOffset(at, 0), TextTransparency = 0 }, 0) -- unchanged letters only glide
			else
				local wait = changed * 0.04
				changed += 1
				if old then leave(old, wait) end
				slots[i] = nil
				if character then
					local label = text(holder, character, at, 10, 16, 20, textSize, color)
					label.TextTransparency = 1
					move(label, { Position = UDim2.fromOffset(at, 0), TextTransparency = 0 }, wait)
					slots[i] = label
				end
			end
			prefix ..= character or ""
		end
	end
	end
	local footer = makeSwapper(root, 4, 400, 152, 14, GREY, 14)
	function setFooter(name) footer("Preset: ", name) end
	setFooter("Default")
end

local pages, tabs = {}, {}
local dragging
local lastPoint = Vector2.zero -- mouse position on the panel
local toggleKey, keyHeld, capturing = config.ToggleKey or Enum.KeyCode.LeftControl, false, false
local registry = {} -- every setting a preset can save
local current = "Home"
local highlight = box(root, 14, 66, 132, 31, WHITE, 0.91, 8)
-- page fade: the old page fades out, then the new one fades in
local fading
local function gather(container, list)
	local function add(o, property) table.insert(list, { o, property, o[property] }) end
	for _, o in ipairs(container:GetDescendants()) do
		if o:FindFirstAncestorWhichIsA("CanvasGroup") then continue end
		if o:IsA("CanvasGroup") then add(o, "GroupTransparency") continue end
		if o:IsA("UIStroke") then add(o, "Transparency") end
		if o:IsA("ScrollingFrame") then add(o, "ScrollBarImageTransparency") end
		if o:IsA("GuiObject") then add(o, "BackgroundTransparency") end
		if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then add(o, "TextTransparency") end
		if o:IsA("ImageLabel") then add(o, "ImageTransparency") end
	end
	return list
end
local function setOpacity(list, a)
	for _, r in ipairs(list) do r[1][r[2]] = 1 - (1 - r[3]) * a end
end
local function finishFade()
	if not fading then return end
	setOpacity(fading.items, 1)
	fading = nil
	for n, page in pairs(pages) do page.Visible = n == current end
end
local function stepFade(dt)
	if not fading then return end
	fading.t += dt / 0.18
	if fading.out then
		setOpacity(fading.items, math.max(0, 1 - fading.t))
		if fading.t >= 1 then
			setOpacity(fading.items, 1)
			for n, page in pairs(pages) do page.Visible = n == current end
			fading = { out = false, t = 0, items = gather(pages[current], {}) }
			setOpacity(fading.items, 0)
		end
	else
		setOpacity(fading.items, math.min(1, fading.t))
		if fading.t >= 1 then finishFade() end
	end
end

-- sidebar: one hover surface glides between buttons, Combat folds open
local GROUPS, PARENT, restore = {}, {}, {}
local ORDER = { "Home", "Settings", "Console" }
local open, hovered = {}, nil
local chevrons, guides = {}, {}
local hover = box(root, 14, 62, 132, 30, WHITE, 1, 8)
highlight.Position, highlight.Size = UDim2.fromOffset(14, 62), UDim2.fromOffset(132, 30)

local function layout()
	local spots, y = {}, 62
	for _, name in ipairs(ORDER) do
		if PARENT[name] then
			if open[PARENT[name]] then
				spots[name] = { x = 40, y = y, w = 106, h = 27 }
				y += 29
			end
		else
			spots[name] = { x = 14, y = y, w = 132, h = 30 }
			y += 33
		end
	end
	return spots
end
local function place(surface, spot, duration)
	tween(surface, { Position = UDim2.fromOffset(spot.x, spot.y), Size = UDim2.fromOffset(spot.w, spot.h) }, duration)
end
local function relayout()
	local spots = layout()
	for name, tab in pairs(tabs) do
		if spots[name] then
			tween(tab.button, { Position = UDim2.fromOffset(spots[name].x, spots[name].y) }, 0.3)
		end
		tab.paint((name == current or name == hovered) and WHITE or GREY)
	end
	for group, line in pairs(guides) do
		tween(line, { Position = UDim2.fromOffset(31, spots[group].y + 33),
			BackgroundTransparency = open[group] and 0.91 or 1 }, 0.3)
	end
	-- a folded sub-page keeps its group lit
	place(highlight, spots[current] or spots[PARENT[current]], 0.35)
end
local function show(name)
	finishFade()
	local previous = current
	current = name
	relayout()
	if previous ~= name then
		fading = { out = true, t = 0, items = gather(pages[previous], {}) }
	else
		pages[name].Visible = true
	end
end

-- true when the sliding highlight is already on this button
local function isActive(name)
	return name == current or (PARENT[current] == name and not open[name])
end

local function toggleGroup(group)
	-- only one group stays open, so the list always fits above the preset line
	local opening = not open[group]
	local changed = {}
	for other in pairs(GROUPS) do
		local value = opening and other == group
		if open[other] ~= value then
			open[other] = value
			table.insert(changed, other)
		end
	end
	local spots = layout()
	for _, each in ipairs(changed) do
		tween(chevrons[each], { Rotation = open[each] and 90 or 0 }, 0.35)
		for _, name in ipairs(GROUPS[each]) do
			local b = tabs[name].button
			if open[each] then
				b.Visible, b.TextTransparency = true, 1
				b.Position = UDim2.fromOffset(spots[name].x + 8, spots[name].y)
				tween(b, { TextTransparency = 0 }, 0.3)
			else
				tween(b, { TextTransparency = 1 }, 0.15)
				task.delay(0.15, function()
					if not open[each] then b.Visible = false end
				end)
			end
		end
	end
	relayout()
end

local function addTab(name, parent, image)
	assert(not tabs[name], "tab names must be unique: " .. name)
	if parent then
		PARENT[name] = parent
		if not GROUPS[parent] then
			GROUPS[parent], open[parent] = {}, false
			chevrons[parent] = icon(tabs[parent].button, "chevron", 72, 8, 14, GREY)
			guides[parent] = box(root, 31, 0, 2, 54, WHITE, 1)
		end
		table.insert(GROUPS[parent], name)
		table.insert(ORDER, table.find(ORDER, parent) + #GROUPS[parent], name)
	elseif not table.find(ORDER, name) then
		table.insert(ORDER, table.find(ORDER, "Settings"), name)
	end
	local tab = button(root, name, parent and 40 or 14, 62, parent and 106 or 132, parent and 27 or 30)
	tab.TextSize, tab.TextXAlignment = parent and 13 or 14, Enum.TextXAlignment.Left
	make("UIPadding", { PaddingLeft = UDim.new(0, parent and 12 or 38) }, tab)
	local picture
	if not parent then
		picture = make("ImageLabel", { Position = UDim2.fromOffset(-27, 7), Size = UDim2.fromOffset(16, 16),
			Image = "rbxassetid://" .. (image or ICONS[name:lower()] or ICONS.gather), ImageColor3 = GREY }, tab)
	else
		tab.Visible, tab.TextTransparency = false, 1
	end
	local function paint(color)
		tween(tab, { TextColor3 = color }, 0.25)
		if picture then tween(picture, { ImageColor3 = color }, 0.25) end
	end
	tabs[name] = { button = tab, paint = paint }
	pages[name] = box(root, 161, 48, WIDTH - 161, HEIGHT - 48, WHITE, 1)
	pages[name].Visible = name == current
	tab.MouseEnter:Connect(function()
		local goal = layout()[name]
		if not goal then return end
		hovered = name
		paint(WHITE)
		if isActive(name) then tween(hover, { BackgroundTransparency = 1 }) return end
		tween(hover, { Position = UDim2.fromOffset(goal.x, goal.y), Size = UDim2.fromOffset(goal.w, goal.h),
			BackgroundTransparency = 0.94 }, 0.25)
	end)
	tab.MouseLeave:Connect(function()
		if current ~= name then paint(GREY) end
		if hovered == name then hovered = nil end
		task.delay(0.08, function()
			if not hovered then tween(hover, { BackgroundTransparency = 1 }) end
		end)
	end)
	tab.Activated:Connect(function()
		tween(hover, { BackgroundTransparency = 1 })
		if GROUPS[name] then toggleGroup(name) else show(name) end
	end)
	relayout()
end
addTab("Home")
addTab("Settings")
addTab("Console")
local Options = {}

-- console
local note
do
	local list = make("ScrollingFrame", { Position = UDim2.fromOffset(30, 58), Size = UDim2.fromOffset(499, 310),
		CanvasSize = UDim2.new(), ScrollBarThickness = 3, ScrollBarImageColor3 = WHITE,
		ScrollBarImageTransparency = 0.6, BackgroundColor3 = WHITE, BackgroundTransparency = 0.97 }, pages.Console)
	local count, lines = 0, {}
	text(pages.Console, "Console", 30, 2, 300, 28, 22, WHITE, Enum.Font.BuilderSansBold)
	text(pages.Console, "What Orbit is doing, live", 30, 30, 400, 18, 14, GREY)
	function note(message)
		count += 1
		local line = text(list, os.date("%H:%M:%S") .. "  " .. message, 8, 0, 480, 18, 13, GREY, Enum.Font.Code)
		line.TextTruncate = Enum.TextTruncate.AtEnd
		table.insert(lines, line)
		if #lines > 100 then table.remove(lines, 1):Destroy() end
		for i, each in ipairs(lines) do each.Position = UDim2.fromOffset(8, 6 + (i - 1) * 18) end
		list.CanvasSize = UDim2.fromOffset(0, #lines * 18 + 12)
		list.CanvasPosition = Vector2.new(0, math.max(0, #lines * 18 - 298) * QUALITY)
	end
end

local function heading(page, title, sub)
	text(page, title, 30, 2, 300, 28, 22, WHITE, Enum.Font.BuilderSansBold)
	text(page, sub, 30, 30, 400, 18, 14, GREY)
end
local function toggleCard(page, name, x, y, w, store, onChange)
	local card = button(page, "", x, y, w, 42)
	card.BackgroundTransparency = 0.96
	make("UIStroke", { Color = WHITE, Transparency = 0.93, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
	local label = text(card, name, 10, 0, w - 54, 42, 13)
	label.TextWrapped = true
	local track = box(card, w - 40, 12, 32, 18, WHITE, 0.85, 9)
	local knob = box(track, 3, 3, 12, 12, WHITE, 0, 6)
	store[name] = false
	local function set(on, quiet)
		local changed = store[name] ~= on
		store[name] = on
		tween(track, { BackgroundTransparency = on and 0.05 or 0.85 })
		tween(knob, { Position = UDim2.fromOffset(on and 17 or 3, 3), BackgroundColor3 = on and BASE or WHITE })
		if onChange then onChange(on) end
		if changed and not quiet then note(name .. (on and " enabled" or " disabled")) end
	end
	registry[name] = { get = function() return store[name] end, set = set }
	card.Activated:Connect(function() set(not store[name]) end)
	return card, set
end
-- reports how far a list is scrolled, in layout pixels, whenever that changes
local function watchScroll(scroll, viewHeight, update)
	local marker = box(scroll, 0, 0, 0, 0, WHITE, 1)
	local function refresh()
		local offset = math.max(0, (scroll.AbsolutePosition.Y - marker.AbsolutePosition.Y) / QUALITY)
		local range = scroll.CanvasSize.Y.Offset - viewHeight
		update(offset, math.clamp(offset / 20, 0, 1), math.clamp((range - offset) / 20, 0, 1))
	end
	marker:GetPropertyChangedSignal("AbsolutePosition"):Connect(refresh)
	scroll:GetPropertyChangedSignal("CanvasSize"):Connect(refresh)
	refresh()
end

-- a scrolling page whose top and bottom edges fade while there is more to see
local function scrollPage(page, canvasHeight, noFade)
	local scroll = make("ScrollingFrame", { Size = UDim2.fromOffset(547, 372), CanvasSize = UDim2.fromOffset(0, canvasHeight),
		ScrollBarThickness = 3, ScrollBarImageColor3 = WHITE, ScrollBarImageTransparency = 0.6,
		ScrollingDirection = Enum.ScrollingDirection.Y }, page)
	if noFade then return scroll end
	local function edge(y, rotation)
		local frame = box(page, 0, y, 538, 40, BASE, 0)
		frame.ZIndex = 6
		return make("UIGradient", { Rotation = rotation, Transparency = NumberSequence.new(1) }, frame)
	end
	local top, bottom = edge(0, 90), edge(332, 270)
	local function shade(gradient, amount)
		gradient.Transparency = NumberSequence.new(1 - amount, 1)
	end
	watchScroll(scroll, 372, function(_, above, below)
		shade(top, above)
		shade(bottom, below)
	end)
	return scroll
end

-- home
local home, center = pages.Home, Enum.TextXAlignment.Center
local pfp = make("ImageLabel", { Position = UDim2.fromOffset(225, 14), Size = UDim2.fromOffset(110, 110),
	Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150",
	BackgroundColor3 = WHITE, BackgroundTransparency = 0.94 }, home)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, pfp)
make("UIStroke", { Color = WHITE, Transparency = 0.8, Thickness = 1.5 }, pfp)
local displayLabel = text(home, player.DisplayName, 0, 136, 559, 40, 34, WHITE, Enum.Font.BuilderSansBold, center)
local userLabel = text(home, "@" .. player.Name, 0, 176, 559, 22, 16, GREY, nil, center)

local function timer(title, x)
	text(home, title, x, 228, 230, 20, 15, GREY, nil, center)
	local pill = box(home, x, 254, 230, 62, WHITE, 0.95, 31)
	make("UIStroke", { Color = WHITE, Transparency = 0.9, Thickness = 1.5 }, pill)
	return text(pill, "0h 00m 00s", 0, 0, 230, 62, 28, WHITE, nil, center)
end
local scriptTime = timer("Script uptime", 40)
local serverTime = timer("Server uptime", 290)
local function format(seconds)
	seconds = math.max(0, math.floor(seconds))
	return string.format("%dh %02dm %02ds", seconds // 3600, seconds // 60 % 60, seconds % 60)
end
-- settings and presets
do
	local page = scrollPage(pages.Settings, 634, true)
	local HttpService = game:GetService("HttpService")
	heading(page, "Settings", "General and presets")

	local RED, GREEN = Color3.fromRGB(240, 65, 75), Color3.fromRGB(60, 200, 110)
	-- a circle that grows from where you click and fades away
	local function addRipple(b)
		local clip = make("CanvasGroup", { Size = UDim2.fromScale(1, 1) }, b)
		make("UICorner", { CornerRadius = UDim.new(0, 10) }, clip)
		b.MouseButton1Down:Connect(function()
			local at = lastPoint - b.AbsolutePosition / QUALITY
			local circle = box(clip, at.X, at.Y, 8, 8, WHITE, 0.7, 500)
			circle.AnchorPoint = Vector2.new(0.5, 0.5)
			local grow = TweenService:Create(circle, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Size = UDim2.fromOffset(520, 520), BackgroundTransparency = 1 })
			grow.Completed:Connect(function() circle:Destroy() end)
			grow:Play()
		end)
	end
	local function action(label, x, y, w, run, tint)
		local b = button(page, label, x, y, w, 34)
		b.BackgroundTransparency, b.TextColor3, b.TextSize = 0.93, WHITE, 13
		addRipple(b)
		b.MouseEnter:Connect(function()
			tween(b, { BackgroundColor3 = tint or WHITE, BackgroundTransparency = tint and 0.55 or 0.86 })
		end)
		b.MouseLeave:Connect(function() tween(b, { BackgroundColor3 = WHITE, BackgroundTransparency = 0.93 }) end)
		b.Activated:Connect(function() run(b) end)
		return b
	end

	toggleCard(page, "Anonymous", 30, 58, 245, Options, function(on)
		pfp.ImageTransparency = on and 1 or 0
		displayLabel.Text = on and "Anonymous" or player.DisplayName
		userLabel.Text = on and "@hidden" or "@" .. player.Name
	end)

	-- auto rejoin after a kick or disconnect
	local rejoining, alive = false, true
	toggleCard(page, "Auto Rejoin", 284, 58, 245, Options)
	local errors = game:GetService("GuiService").ErrorMessageChanged:Connect(function(message)
		if message == "" or rejoining or not Options["Auto Rejoin"] then return end
		rejoining = true
		task.spawn(function()
			while alive and Options["Auto Rejoin"] do
				note("Disconnected, trying to rejoin")
				task.wait(10)
				if alive and Options["Auto Rejoin"] then
					pcall(function() game:GetService("TeleportService"):Teleport(game.PlaceId, player) end)
				end
			end
			rejoining = false
		end)
	end)
	table.insert(restore, function()
		alive = false
		errors:Disconnect()
	end)

	-- toggle key, styled and sized like the toggles beside it
	local keyButton = button(page, "", 30, 106, 245, 42)
	keyButton.BackgroundTransparency, keyButton.TextColor3, keyButton.TextSize = 0.96, WHITE, 13
	make("UIStroke", { Color = WHITE, Transparency = 0.93, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, keyButton)
	addRipple(keyButton)
	keyButton.Activated:Connect(function()
		capturing = true
		keyButton.Text = "Press a key..."
	end)
	local function setKey(key)
		toggleKey = key
		keyButton.Text = "Toggle key: " .. key.Name
	end
	setKey(toggleKey)
	local capture = UIS.InputBegan:Connect(function(input)
		if not capturing or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		capturing, keyHeld = false, true
		setKey(input.KeyCode)
		note(input.KeyCode.Name .. " now shows and hides Orbit")
	end)
	table.insert(restore, function() capture:Disconnect() end)

	-- presets are kept in a file on this device
	local FILE = "orbit_presets.json"
	local store = { presets = {}, auto = nil }
	pcall(function()
		local saved = HttpService:JSONDecode(readfile(FILE))
		if type(saved.presets) == "table" then
			store.presets, store.auto = saved.presets, saved.auto
		end
	end)
	local function persist()
		local ok = pcall(function() writefile(FILE, HttpService:JSONEncode(store)) end)
		if not ok then note("Could not save presets to a file") end
	end

	local function capturePreset()
		local data = { key = toggleKey.Name, values = {} }
		for name, entry in pairs(registry) do data.values[name] = entry.get() end
		return data
	end
	local function apply(data)
		local function one(name)
			local entry, value = registry[name], data.values[name]
			if entry and type(value) == type(entry.get()) and value ~= entry.get() then entry.set(value) end
		end
		for name in pairs(data.values) do one(name) end
		local ok, key = pcall(function() return Enum.KeyCode[data.key] end)
		if ok and key then setKey(key) end
	end

	local selected, active
	local function setActive(name)
		if name == active then return end
		active = name
		setFooter(name or "Default")
	end
	text(page, "Presets", 30, 162, 300, 18, 14, GREY)
	local picker, refresh, autoButton, showPicked
	local function names()
		local list = {}
		for name in pairs(store.presets) do table.insert(list, name) end
		table.sort(list)
		return list
	end
	local function step(direction)
		local list = names()
		if #list == 0 then return end
		local index = table.find(list, selected) or 1
		selected = list[(index - 1 + direction) % #list + 1]
		refresh()
	end
	action("<", 30, 184, 40, function() step(-1) end)
	picker = action("", 78, 184, 403, function() step(1) end)
	showPicked = makeSwapper(picker, 0, 7, 403, 13, WHITE, 30)
	action(">", 489, 184, 40, function() step(1) end)

	local nameBox = make("TextBox", { Position = UDim2.fromOffset(30, 226), Size = UDim2.fromOffset(499, 34), Text = "",
		PlaceholderText = "Preset name", ClearTextOnFocus = false, ClipsDescendants = true, TextSize = 13,
		Font = Enum.Font.BuilderSans, TextColor3 = WHITE, PlaceholderColor3 = GREY,
		TextXAlignment = Enum.TextXAlignment.Left, BackgroundColor3 = WHITE, BackgroundTransparency = 0.95 }, page)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, nameBox)
	make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, nameBox)

	function refresh()
		if not store.presets[selected] then selected = names()[1] end
		showPicked("", selected or "No presets yet")
		autoButton.Text = selected and store.auto == selected and "Auto load: on" or "Auto load: off"
	end
	local function newName()
		local name = nameBox.Text:match("^%s*(.-)%s*$"):sub(1, 30)
		if name == "" then nameBox:CaptureFocus() return nil end
		if store.presets[name] then note("That name is already used") return nil end
		return name
	end

	action("Create", 30, 268, 161, function()
		local name = newName()
		if not name then return end
		store.presets[name], selected = capturePreset(), name
		persist() refresh() setActive(name) note("Created " .. name)
	end, GREEN)
	action("Rename", 199, 268, 161, function()
		if not selected then return end
		local name = newName()
		if not name then return end
		store.presets[name], store.presets[selected] = store.presets[selected], nil
		if store.auto == selected then store.auto = name end
		if active == selected then setActive(name) end
		selected = name
		persist() refresh() note("Renamed to " .. name)
	end)
	local armed
	action("Delete", 368, 268, 161, function(b)
		if not selected then return end
		if armed ~= selected then
			armed, b.Text = selected, "Click again"
			task.delay(3, function() armed, b.Text = nil, "Delete" end)
			return
		end
		local old = selected
		store.presets[old] = nil
		if store.auto == old then store.auto = nil end
		if active == old then setActive(nil) end
		armed, b.Text = nil, "Delete"
		persist() refresh() note("Deleted " .. old)
	end, RED)
	action("Overwrite", 30, 310, 161, function()
		if not selected then return end
		store.presets[selected] = capturePreset()
		persist() setActive(selected) note("Overwrote " .. selected)
	end)
	action("Load", 199, 310, 161, function()
		if not selected then return end
		apply(store.presets[selected])
		setActive(selected)
		note("Loaded " .. selected)
	end)
	autoButton = action("", 368, 310, 161, function()
		if not selected then return end
		if store.auto == selected then store.auto = nil else store.auto = selected end
		persist() refresh() note(store.auto and "Auto loads " .. selected or "Auto load off")
	end)

	-- the current config as readable JSON; copy it, or paste another over it and import
	text(page, "Export / Import", 30, 374, 300, 18, 14, GREY)
	local frame = box(page, 30, 396, 499, 180, WHITE, 0.95, 8)
	local view = make("ScrollingFrame", { Size = UDim2.fromOffset(499, 180), CanvasSize = UDim2.fromOffset(0, 180),
		ScrollBarThickness = 3, ScrollBarImageColor3 = WHITE, ScrollBarImageTransparency = 0.6,
		ScrollingDirection = Enum.ScrollingDirection.Y }, frame)
	local codeBox = make("TextBox", { Size = UDim2.fromOffset(495, 180), Text = "", ClearTextOnFocus = false,
		MultiLine = true, TextWrapped = true, TextSize = 13, Font = Enum.Font.Code, TextColor3 = WHITE,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, view)
	make("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, codeBox)
	codeBox:GetPropertyChangedSignal("Text"):Connect(function()
		local rows = 0
		for line in (codeBox.Text .. "\n"):gmatch("([^\n]*)\n") do
			rows += math.max(1, math.ceil(#line / 60))
		end
		local height = math.max(180, rows * 13 + 30)
		codeBox.Size, view.CanvasSize = UDim2.fromOffset(495, height), UDim2.fromOffset(0, height)
	end)

	local function configText()
		local function quote(value) return HttpService:JSONEncode(value) end
		local data, keys, lines = capturePreset(), {}, {}
		for name in pairs(data.values) do table.insert(keys, name) end
		table.sort(keys)
		for i, name in ipairs(keys) do
			lines[i] = "    " .. quote(name) .. ": " .. tostring(data.values[name])
		end
		return '{\n  "orbit": 1,\n  "name": ' .. quote(selected or "My preset") .. ',\n  "key": ' .. quote(data.key)
			.. ',\n  "values": {\n' .. table.concat(lines, ",\n") .. "\n  }\n}"
	end
	local shown = ""
	local function showConfig()
		shown = configText()
		codeBox.Text = shown
	end
	-- keeps the box up to date, but never overwrites something you typed or pasted
	task.spawn(function()
		while alive do
			task.wait(1)
			if codeBox.Text == shown and not codeBox:IsFocused() and configText() ~= shown then showConfig() end
		end
	end)

	action("Export", 30, 584, 245, function()
		showConfig()
		local copied = setclipboard and pcall(setclipboard, shown)
		note(copied and "Copied to clipboard" or "Copy the text from the box")
	end)
	action("Import", 284, 584, 245, function()
		local ok, code = pcall(HttpService.JSONDecode, HttpService, codeBox.Text)
		if not ok or type(code) ~= "table" or code.orbit ~= 1 or type(code.name) ~= "string"
			or type(code.values) ~= "table" then
			note("That is not an Orbit preset")
			return
		end
		local base = code.name:sub(1, 30)
		local name = base
		while store.presets[name] do name ..= " copy" end
		local data = { key = code.key, values = code.values }
		store.presets[name], selected = data, name
		apply(data)
		persist() refresh() showConfig() setActive(name) note("Imported " .. name)
	end)
	refresh()

	task.defer(function()
		local name = store.auto
		if name and store.presets[name] then
			selected = name
			apply(store.presets[name])
			refresh()
			setActive(name)
			note("Auto loaded " .. name)
		end
		showConfig()
		note("Press " .. toggleKey.Name .. " to show or hide Orbit")
	end)
end
show("Home")

local function makeTab(name)
	local scroll = scrollPage(pages[name], 372, true)
	local items = {}
	local function reflow()
		local y, column = 12, 0
		for _, item in ipairs(items) do
			if column == 1 and not item.half then y, column = y + items.pending, 0 end
			local x = column == 1 and 284 or 30
			tween(item.frame, { Position = UDim2.fromOffset(x, y) }, 0.35)
			if not item.half then
				y += item.height + 10
			elseif column == 0 then
				column, item.last = 1, item.height + 10
				items.pending = item.last
			else
				column, y = 0, y + item.height + 10
			end
		end
		if column == 1 then y += items.pending end
		tween(scroll, { CanvasSize = UDim2.fromOffset(0, y + 8) }, 0.35)
	end
	local function add(height, half)
		local item = { frame = box(scroll, 30, 12, half and 245 or 499, height, WHITE, 1), height = height, half = half,
			last = height + 10 }
		table.insert(items, item)
		reflow()
		return item.frame, item
	end
	local function run(callback, value)
		if callback then task.spawn(callback, value) end
	end

	local Tab = {}
	function Tab:CreateSubTab(sub)
		addTab(sub, name)
		return makeTab(sub)
	end
	function Tab:CreateSection(title)
		text(add(20), title, 0, 0, 499, 20, 14, GREY)
	end
	function Tab:CreateToggle(o)
		local frame = add(42, true)
		local _, set = toggleCard(frame, o.Name, 0, 0, 245, {}, function(on) run(o.Callback, on) end)
		registry[name .. "/" .. o.Name] = registry[o.Name]
		registry[o.Name] = nil
		if o.Default then set(true, true) end
		return { Set = set }
	end
	function Tab:CreateButton(o)
		local b = button(add(36), o.Name, 0, 0, 499, 36)
		b.BackgroundTransparency, b.TextColor3, b.TextSize = 0.92, WHITE, 14
		b.Activated:Connect(function() run(o.Callback) end)
	end
	function Tab:CreateTextbox(o)
		local field = make("TextBox", { Size = UDim2.fromOffset(499, 34), Text = "", PlaceholderText = o.Name,
			ClearTextOnFocus = false, ClipsDescendants = true, TextSize = 13, Font = Enum.Font.BuilderSans,
			TextColor3 = WHITE, PlaceholderColor3 = GREY, BackgroundColor3 = WHITE, BackgroundTransparency = 0.95 }, add(34))
		make("UICorner", { CornerRadius = UDim.new(0, 8) }, field)
		field.FocusLost:Connect(function() run(o.Callback, field.Text) end)
		return { Get = function() return field.Text end }
	end
	function Tab:CreateSlider(o)
		local frame = add(40)
		text(frame, o.Name, 0, 0, 300, 18, 14)
		local label = text(frame, "", 299, 0, 200, 18, 14, GREY, nil, Enum.TextXAlignment.Right)
		local hit = button(frame, "", 0, 20, 499, 18)
		local rail = box(hit, 0, 6, 499, 6, WHITE, 0.85, 3)
		local fill = box(rail, 0, 0, 0, 6, WHITE, 0, 3)
		local value
		local function set(v)
			v = math.clamp(math.floor(v + 0.5), o.Min, o.Max)
			if v == value then return end
			value, label.Text = v, tostring(v)
			fill.Size = UDim2.fromOffset(499 * (v - o.Min) / (o.Max - o.Min), 6)
			run(o.Callback, v)
		end
		set(o.Default or o.Min)
		hit.MouseButton1Down:Connect(function()
			dragging = function()
				set(o.Min + (o.Max - o.Min) * math.clamp((lastPoint.X - rail.AbsolutePosition.X / QUALITY) / 499, 0, 1))
			end
		end)
		registry[name .. "/" .. o.Name] = { get = function() return value end, set = set }
		return { Set = set }
	end
	-- a multi-select list that slides open, with faded edges
	function Tab:CreateDropdown(o)
		local frame, item = add(40)
		local header = button(frame, "", 0, 0, 499, 40)
		header.BackgroundTransparency = 0.96
		text(header, o.Name, 12, 0, 300, 40, 13)
		local arrow = icon(header, "chevron", 474, 13, 14, GREY)
		local holder = make("CanvasGroup", { Position = UDim2.fromOffset(0, 46), Size = UDim2.fromOffset(499, 0) }, frame)
		local fade = make("UIGradient", { Rotation = 90 }, holder)
		local list = make("ScrollingFrame", { Size = UDim2.fromOffset(499, 150), ScrollBarThickness = 3,
			CanvasSize = UDim2.fromOffset(0, #o.Options * 46) }, holder)
		local selected = {}
		for i, option in ipairs(o.Options) do
			local _, set = toggleCard(list, option, 6, (i - 1) * 46 + 2, 483, selected, function() run(o.Callback, selected) end)
			registry[name .. "/" .. o.Name .. "/" .. option] = registry[option]
			registry[option] = nil
			if o.Default and table.find(o.Default, option) then set(true, true) end
		end
		watchScroll(list, 150, function(_, top, bottom)
			fade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, top), NumberSequenceKeypoint.new(0.27, 0),
				NumberSequenceKeypoint.new(0.73, 0), NumberSequenceKeypoint.new(1, bottom) })
		end)
		local opened = false
		header.Activated:Connect(function()
			opened = not opened
			item.height = opened and 196 or 40
			tween(arrow, { Rotation = opened and 90 or 0 }, 0.35)
			tween(holder, { Size = UDim2.fromOffset(499, opened and 150 or 0) }, 0.35)
			tween(frame, { Size = UDim2.fromOffset(499, item.height) }, 0.35)
			reflow()
		end)
		return { Selected = selected }
	end
	return Tab
end

local Window = {}
function Window:CreateTab(name, image)
	addTab(name, nil, image)
	return makeTab(name)
end
function Window:Log(message) note(message) end
function Window:OnClose(callback) table.insert(restore, callback) end

-- show, hide, close with fades
local blur = Instance.new("BlurEffect")
blur.Name, blur.Size, blur.Parent = "OrbitBlur", 0, game:GetService("Lighting")

-- darkens the game behind the panel without darkening the panel itself
local dimPart = Instance.new("Part")
dimPart.Anchored, dimPart.Transparency = true, 1
dimPart.CanCollide, dimPart.CanTouch, dimPart.CanQuery, dimPart.CastShadow = false, false, false, false
dimPart.Parent = workspace
local dimGui = make("SurfaceGui", { Adornee = dimPart, Face = Enum.NormalId.Front, AlwaysOnTop = true,
	LightInfluence = 0, ResetOnSpawn = false }, playerGui)
local dim = box(dimGui, 0, 0, 0, 0, Color3.new(0, 0, 0), 1)
dim.Size = UDim2.fromScale(1, 1)

-- topbar button: a clone of Roblox's own, so its spacing matches
local hud, topButton
local REST, HOVER = Color3.fromRGB(18, 18, 21), Color3.fromRGB(34, 35, 41)
pcall(function()
	local node = game:GetService("CoreGui")
	for _, child in ipairs({ "TopBarApp", "TopBarApp", "TopBarFrame", "TopLeftFrame", "Controls" }) do
		node = assert(node:WaitForChild(child, 3))
	end
	local previous = node:FindFirstChild("OrbitButton")
	if previous then previous:Destroy() end
	local clone = assert(node:WaitForChild("TriggerPoint", 3)):Clone()
	clone.Name, clone.LayoutOrder = "OrbitButton", 9999
	for _, d in ipairs(clone:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d.Name == "Hover" or d.Name == "Highlight" or d.Name == "HoverLayer" or d.Name == "Icon" then
			d:Destroy()
		end
	end
	clone.Image, clone.ImageTransparency, clone.AutoButtonColor = "", 1, false
	clone.Parent = node
	topButton = clone
end)
if not topButton then
	-- fallback for places where CoreGui cannot be reached, such as Studio
	hud = make("ScreenGui", { Name = "OrbitHud", ResetOnSpawn = false, IgnoreGuiInset = true }, playerGui)
	topButton = make("ImageButton", { Position = UDim2.fromOffset(116, 11), Size = UDim2.fromOffset(44, 44) }, hud)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, topButton)
end
topButton.BackgroundColor3, topButton.BackgroundTransparency = REST, 0.08
make("ImageLabel", { Name = "OrbitIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(28, 28), Image = logoImage, ZIndex = 5 }, topButton)
topButton.MouseEnter:Connect(function() tween(topButton, { BackgroundColor3 = HOVER }) end)
topButton.MouseLeave:Connect(function() tween(topButton, { BackgroundColor3 = REST }) end)

local alpha, target, closing = 0, 1, false
local records = {}
local function snapshot()
	table.clear(records)
	gather(root, records)
end
local function applyFade(a)
	for _, r in ipairs(records) do r[1][r[2]] = 1 - (1 - r[3]) * a end
	blur.Size = 20 * a
	dim.BackgroundTransparency = 1 - 0.4 * a
end

local function setVisible(value)
	if closing then return end
	finishFade()
	if alpha >= 1 then snapshot() end
	target = value and 1 or 0
	part.CanQuery = value
	if value then gui.Enabled, dimGui.Enabled = true, true end
end
local function toggle() setVisible(target == 0) end
topButton.Activated:Connect(toggle)

-- Right Ctrl: listens for the press and also checks every frame, in case the game swallows the event
local function keyPressed()
	if keyHeld or capturing then return end
	keyHeld = true
	if not UIS:GetFocusedTextBox() then toggle() end
end
local keyConnection = UIS.InputBegan:Connect(function(input)
	if input.KeyCode == toggleKey then keyPressed() end
end)

local releaseConnection = UIS.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = nil end
end)

local function cleanup()
	RunService:UnbindFromRenderStep("GridPanel")
	keyConnection:Disconnect()
	releaseConnection:Disconnect()
	for _, undo in ipairs(restore) do undo() end
	topButton:Destroy()
	for _, object in ipairs({ gui, part, dimGui, dimPart, blur }) do object:Destroy() end
	if hud then hud:Destroy() end
	env.OrbitCleanup = nil
end
env.OrbitCleanup = cleanup

local function windowButton(x, size, hoverColor, angles)
	local b = button(root, "", x, 26 - (size + 10) / 2, size + 12, size + 10)
	local bars = {}
	for _, angle in ipairs(angles) do
		local bar = box(b, (size + 12) / 2, (size + 10) / 2, size * 0.8, 2, WHITE, 0, 1)
		bar.AnchorPoint, bar.Rotation = Vector2.new(0.5, 0.5), angle
		table.insert(bars, bar)
	end
	local function paint(color)
		for _, bar in ipairs(bars) do tween(bar, { BackgroundColor3 = color }, 0.3) end
	end
	b.MouseEnter:Connect(function() paint(hoverColor) end)
	b.MouseLeave:Connect(function() paint(WHITE) end)
	return b
end
windowButton(640, 18, Color3.fromRGB(70, 140, 255), { 0 }).Activated:Connect(function() setVisible(false) end)
windowButton(674, 22, Color3.fromRGB(240, 65, 75), { 45, -45 }).Activated:Connect(function()
	setVisible(false)
	topButton.Visible = false
	closing = true
end)

snapshot()
applyFade(0)

local MAX_TILT = 1.5 -- degrees
local tilt, tiltSpeed = Vector2.zero, Vector2.zero

RunService:BindToRenderStep("GridPanel", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if UIS:IsKeyDown(toggleKey) then keyPressed() else keyHeld = false end
	-- uses the server script's start time if present, otherwise an estimate
	local started = workspace:GetAttribute("ServerStarted")
	scriptTime.Text = format(os.clock() - scriptStart)
	serverTime.Text = format(started and workspace:GetServerTimeNow() - started or workspace.DistributedGameTime)
	stepFade(dt)
	if alpha ~= target then
		alpha = target > alpha and math.min(1, alpha + dt / 0.35) or math.max(0, alpha - dt / 0.35)
		applyFade(alpha)
		if alpha == 0 then
			if closing then cleanup() return end
			gui.Enabled, dimGui.Enabled = false, false
		end
	end
	if alpha == 0 then return end
	updateShimmer()
	local camera = workspace.CurrentCamera
	local screen = camera.ViewportSize
	local viewHeight = 2 * DISTANCE * math.tan(math.rad(camera.FieldOfView) / 2)
	local width = math.min(viewHeight * screen.X / screen.Y * 0.6, viewHeight * 0.65 * WIDTH / HEIGHT)
	local size = Vector3.new(width, width * HEIGHT / WIDTH, 0.05)

	-- a canvas much bigger than it looks on screen makes fine detail flicker while tilting
	local onScreen = width / (viewHeight * screen.X / screen.Y) * screen.X
	local wanted = math.clamp(math.floor(onScreen * 1.15 / WIDTH * 20 + 0.5) / 20, 1, 2)
	if wanted ~= QUALITY then
		QUALITY = wanted
		rootScale.Scale = wanted
		gui.CanvasSize = Vector2.new(WIDTH, HEIGHT) * wanted
	end

	local mouse = UIS:GetMouseLocation()
	local goal = Vector2.new(math.clamp(mouse.X / screen.X * 2 - 1, -1, 1), math.clamp(mouse.Y / screen.Y * 2 - 1, -1, 1))
	local step = math.min(dt, 1 / 30)
	tiltSpeed += ((goal - tilt) * 140 - tiltSpeed * 18) * step
	tilt += tiltSpeed * step
	local cf = camera.CFrame * CFrame.new(0, 0, -DISTANCE)
		* CFrame.Angles(math.rad(tilt.Y * MAX_TILT), math.pi + math.rad(tilt.X * MAX_TILT), 0)
	part.Size, part.CFrame = size, cf
	dimPart.Size = Vector3.new(viewHeight * screen.X / screen.Y * 2, viewHeight * 2, 0.05)
	dimPart.CFrame = camera.CFrame * CFrame.new(0, 0, -(DISTANCE + 2)) * CFrame.Angles(0, math.pi, 0)

	-- where the mouse ray hits the panel, in canvas pixels
	local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	local origin = cf:PointToObjectSpace(ray.Origin)
	local direction = cf:VectorToObjectSpace(ray.Direction)
	local hit = origin + direction * ((-size.Z / 2 - origin.Z) / direction.Z)
	local point = Vector2.new((0.5 - hit.X / size.X) * WIDTH, (0.5 - hit.Y / size.Y) * HEIGHT)

	if dragging then dragging(point.X) end
	lastPoint = point
	glowAt = glowAt:Lerp(point - Vector2.new(161, 0), math.min(1, dt * 14))
	glow.Position = UDim2.fromOffset(glowAt.X, glowAt.Y)
end)

return Window
end

return Orbit
