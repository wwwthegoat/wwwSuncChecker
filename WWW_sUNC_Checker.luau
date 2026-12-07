--// WWW sUNC Checker
--// Checks executor functions (sUNC-style) and shows what's passing, failing and missing.
--// RightShift = hide / show

local Players          = game:GetService("Players")
local UIS              = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local CoreGui          = game:GetService("CoreGui")

---------------------------------------------------------------------
-- helpers
---------------------------------------------------------------------
local function resolve(path)
	local ok, val = pcall(function()
		local cur = getfenv()
		for part in path:gmatch("[^%.]+") do
			if cur == nil then return nil end
			cur = cur[part]
		end
		return cur
	end)
	if ok then return val end
	return nil
end

local function need(path)
	local v = resolve(path)
	if v == nil then error("requires " .. path, 0) end
	return v
end

local function eq(a, b, msg)
	if a ~= b then error(msg or "unexpected result", 0) end
end

local function tmp()
	return "www_sunc_" .. tostring(math.random(100000, 999999))
end

local function cleanFile(p) pcall(function() local d = resolve("delfile") if d then d(p) end end) end
local function cleanDir(p)  pcall(function() local d = resolve("delfolder") if d then d(p) end end) end

---------------------------------------------------------------------
-- test list
---------------------------------------------------------------------
local tests, categories, seenCat = {}, {}, {}

local function add(cat, name, fn, alias)
	if not seenCat[cat] then seenCat[cat] = true categories[#categories + 1] = cat end
	tests[#tests + 1] = { cat = cat, name = name, fn = fn, alias = alias }
end

-- Cache
add("Cache", "cache.invalidate", function(f)
	local c = Instance.new("Folder")
	local p = Instance.new("Part", c)
	f(p)
	assert(p ~= c:FindFirstChild("Part"), "reference was not invalidated")
end)
add("Cache", "cache.iscached", function(f)
	local p = Instance.new("Part")
	eq(f(p), true, "fresh instance should be cached")
	need("cache.invalidate")(p)
	eq(f(p), false, "invalidated instance should not be cached")
end)
add("Cache", "cache.replace", function(f)
	local c = Instance.new("Folder")
	local p = Instance.new("Part", c)
	local fake = Instance.new("Part")
	f(p, fake)
	eq(c:FindFirstChild("Part"), fake, "reference was not replaced")
end)
add("Cache", "cloneref", function(f)
	local p = Instance.new("Part")
	local c = f(p)
	assert(c ~= p, "clone equals original")
	c.Name = "www"
	eq(p.Name, "www", "clone does not point to the same instance")
end)
add("Cache", "compareinstances", function(f)
	local p = Instance.new("Part")
	eq(f(p, p), true)
	eq(f(p, need("cloneref")(p)), true, "clone should compare equal")
end)

-- Closures
add("Closures", "checkcaller", function(f) eq(f(), true, "should be true from executor") end)
add("Closures", "clonefunction", function(f)
	local function a() return "x" end
	local b = f(a)
	assert(a ~= b, "clone equals original")
	eq(b(), "x")
end)
add("Closures", "getcallingscript")
add("Closures", "hookfunction", function(f)
	local function a() return 1 end
	local old = f(a, function() return 2 end)
	eq(a(), 2, "hook not applied")
	eq(old(), 1, "original not returned")
end, { "replaceclosure" })
add("Closures", "iscclosure", function(f)
	eq(f(print), true)
	eq(f(function() end), false)
end)
add("Closures", "islclosure", function(f)
	eq(f(function() end), true)
	eq(f(print), false)
end)
add("Closures", "isexecutorclosure", function(f)
	eq(f(function() end), true)
	eq(f(print), false)
end, { "checkclosure", "isourclosure" })
add("Closures", "loadstring", function(f)
	eq(f("return 123")(), 123)
end)
add("Closures", "newcclosure", function(f)
	local c = f(function() return 5 end)
	eq(c(), 5)
	local ic = resolve("iscclosure")
	if ic then eq(ic(c), true, "result is not a C closure") end
end)
add("Closures", "restorefunction", function(f)
	local function a() return 1 end
	need("hookfunction")(a, function() return 2 end)
	f(a)
	eq(a(), 1, "function not restored")
end)

-- Crypt
add("Crypt", "crypt.base64encode", function(f) eq(f("test"), "dGVzdA==") end,
	{ "crypt.base64_encode", "crypt.base64.encode", "base64encode", "base64_encode" })
add("Crypt", "crypt.base64decode", function(f) eq(f("dGVzdA=="), "test") end,
	{ "crypt.base64_decode", "crypt.base64.decode", "base64decode", "base64_decode" })
add("Crypt", "crypt.encrypt", function(f)
	local key = need("crypt.generatekey")()
	local enc, iv = f("secret", key, nil, "CBC")
	assert(enc and enc ~= "secret", "data not encrypted")
	eq(need("crypt.decrypt")(enc, key, iv, "CBC"), "secret", "roundtrip failed")
end)
add("Crypt", "crypt.decrypt", function(f)
	local key = need("crypt.generatekey")()
	local enc, iv = need("crypt.encrypt")("secret", key, nil, "CBC")
	eq(f(enc, key, iv, "CBC"), "secret")
end)
add("Crypt", "crypt.generatebytes", function(f)
	local b = f(16)
	eq(type(b), "string")
	assert(#b > 0, "empty result")
end)
add("Crypt", "crypt.generatekey", function(f)
	local k = f()
	eq(type(k), "string")
	assert(#k > 0, "empty result")
end)
add("Crypt", "crypt.hash", function(f)
	eq(f("test", "sha256"):lower(), "9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08")
end)

-- Debug
add("Debug", "debug.getconstant", function(f)
	local function t() return "fizz" end
	eq(f(t, 1), "fizz")
end)
add("Debug", "debug.getconstants", function(f)
	local function t() return "fizz" end
	local found = false
	for _, v in pairs(f(t)) do if v == "fizz" then found = true end end
	assert(found, "constant not found")
end)
add("Debug", "debug.getinfo", function(f)
	eq(type(f(function() end)), "table")
end)
add("Debug", "debug.getproto", function(f)
	local function outer() local function inner() return true end return inner end
	local p = f(outer, 1, true)
	assert(type(p) == "table" and #p > 0, "no proto returned")
end)
add("Debug", "debug.getprotos", function(f)
	local function outer() local function inner() return true end return inner end
	local p = f(outer)
	assert(type(p) == "table" and #p > 0, "no protos returned")
end)
add("Debug", "debug.getstack", function(f)
	local function a() local x = "hi" local s = f(1) return s end
	eq(type(a()), "table")
end)
add("Debug", "debug.setstack", function(f)
	local function a() local x = 1 f(1, 1, "set") return x end
	eq(a(), "set")
end)
add("Debug", "debug.getupvalue", function(f)
	local up = "u"
	local function a() return up end
	eq(f(a, 1), "u")
end)
add("Debug", "debug.getupvalues", function(f)
	local up = "u"
	local function a() return up end
	local t = f(a)
	eq(type(t), "table")
	eq(t[1], "u")
end)
add("Debug", "debug.setupvalue", function(f)
	local up = "old"
	local function a() return up end
	f(a, 1, "new")
	eq(a(), "new")
end)
add("Debug", "debug.setconstant", function(f)
	local function t() return "fizz" end
	f(t, 1, "buzz")
	eq(t(), "buzz")
end)

-- Filesystem
add("Filesystem", "writefile", function(f)
	local n = tmp()
	f(n, "x")
	local ok, r = pcall(need("readfile"), n)
	cleanFile(n)
	assert(ok, r)
	eq(r, "x")
end)
add("Filesystem", "readfile", function(f)
	local n = tmp()
	need("writefile")(n, "hello")
	local ok, r = pcall(f, n)
	cleanFile(n)
	assert(ok, r)
	eq(r, "hello")
end)
add("Filesystem", "appendfile", function(f)
	local n = tmp()
	need("writefile")(n, "a")
	f(n, "b")
	local r = need("readfile")(n)
	cleanFile(n)
	eq(r, "ab")
end)
add("Filesystem", "listfiles", function(f)
	local d = tmp()
	need("makefolder")(d)
	need("writefile")(d .. "/a.txt", "")
	local ok, r = pcall(f, d)
	cleanFile(d .. "/a.txt") cleanDir(d)
	assert(ok, r)
	eq(#r, 1)
end)
add("Filesystem", "isfile", function(f)
	local n = tmp()
	need("writefile")(n, "")
	local a = f(n)
	cleanFile(n)
	eq(a, true)
	eq(f(n), false, "deleted file still reported")
end)
add("Filesystem", "isfolder", function(f)
	local d = tmp()
	need("makefolder")(d)
	local a = f(d)
	cleanDir(d)
	eq(a, true)
end)
add("Filesystem", "makefolder", function(f)
	local d = tmp()
	f(d)
	local a = need("isfolder")(d)
	cleanDir(d)
	eq(a, true)
end)
add("Filesystem", "delfolder", function(f)
	local d = tmp()
	need("makefolder")(d)
	f(d)
	eq(need("isfolder")(d), false)
end)
add("Filesystem", "delfile", function(f)
	local n = tmp()
	need("writefile")(n, "")
	f(n)
	eq(need("isfile")(n), false)
end)
add("Filesystem", "loadfile", function(f)
	local n = tmp()
	need("writefile")(n, "return 7")
	local ok, fn = pcall(f, n)
	cleanFile(n)
	assert(ok, fn)
	eq(fn(), 7)
end)
add("Filesystem", "dofile")

-- Input
add("Input", "isrbxactive", function(f) eq(type(f()), "boolean") end, { "isgameactive" })
add("Input", "mouse1click")
add("Input", "mouse1press")
add("Input", "mouse1release")
add("Input", "mouse2click")
add("Input", "mouse2press")
add("Input", "mouse2release")
add("Input", "mousemoveabs")
add("Input", "mousemoverel")
add("Input", "mousescroll")

-- Instances
add("Instances", "fireclickdetector")
add("Instances", "fireproximityprompt")
add("Instances", "firetouchinterest")
add("Instances", "getcallbackvalue", function(f)
	local b = Instance.new("BindableFunction")
	local fn = function() end
	b.OnInvoke = fn
	eq(f(b, "OnInvoke"), fn)
end)
add("Instances", "getconnections", function(f)
	local e = Instance.new("BindableEvent")
	e.Event:Connect(function() end)
	local c = f(e.Event)
	eq(type(c), "table")
	assert(#c > 0, "no connections returned")
end)
add("Instances", "getcustomasset")
add("Instances", "gethiddenproperty", function(f)
	assert(f(Instance.new("Part"), "Size") ~= nil, "nil returned")
end)
add("Instances", "sethiddenproperty", function(f)
	local p = Instance.new("Part")
	f(p, "Size", Vector3.new(5, 5, 5))
	eq(p.Size, Vector3.new(5, 5, 5))
end)
add("Instances", "gethui", function(f) eq(typeof(f()), "Instance") end)
add("Instances", "getinstances", function(f)
	local t = f()
	eq(type(t), "table")
	assert(#t > 0, "empty result")
end)
add("Instances", "getnilinstances", function(f) eq(type(f()), "table") end)
add("Instances", "isscriptable", function(f) eq(f(Instance.new("Part"), "Size"), true) end)
add("Instances", "setscriptable", function(f)
	local was = f(Instance.new("Part"), "Size", false)
	eq(was, true, "should return previous state")
end)
add("Instances", "setrbxclipboard")

-- Metatable
add("Metatable", "getrawmetatable", function(f) eq(type(f(game)), "table") end)
add("Metatable", "getnamecallmethod")
add("Metatable", "hookmetamethod", function(f)
	local obj = setmetatable({}, { __index = function() return false end, __metatable = "locked" })
	local ref = f(obj, "__index", function() return true end)
	eq(obj.test, true, "hook not applied")
	eq(ref(), false, "original not returned")
end)
add("Metatable", "isreadonly", function(f)
	local t = {}
	table.freeze(t)
	eq(f(t), true)
end)
add("Metatable", "setrawmetatable", function(f)
	local o = setmetatable({}, { __metatable = "locked" })
	f(o, { __index = function() return "ok" end })
	eq(o.x, "ok")
end)
add("Metatable", "setreadonly", function(f)
	local t = { x = 1 }
	table.freeze(t)
	f(t, false)
	t.x = 2
	eq(t.x, 2)
end)

-- Miscellaneous
add("Miscellaneous", "identifyexecutor", function(f) eq(type(f()), "string") end, { "getexecutorname" })
add("Miscellaneous", "lz4compress", function(f)
	local raw = "Hello, world!"
	local c = f(raw)
	eq(type(c), "string")
	eq(need("lz4decompress")(c, #raw), raw)
end)
add("Miscellaneous", "lz4decompress", function(f)
	local raw = "Hello, world!"
	eq(f(need("lz4compress")(raw), #raw), raw)
end)
add("Miscellaneous", "messagebox")
add("Miscellaneous", "queue_on_teleport", nil, { "queueonteleport", "syn.queue_on_teleport" })
add("Miscellaneous", "request", function(f)
	local r = f({ Url = "https://httpbin.org/user-agent", Method = "GET" })
	eq(type(r), "table")
	eq(r.StatusCode, 200, "status " .. tostring(r.StatusCode))
	assert(type(r.Body) == "string", "no body")
end, { "http_request", "syn.request", "http.request" })
add("Miscellaneous", "setclipboard", nil, { "toclipboard" })
add("Miscellaneous", "setfpscap")

-- Scripts
add("Scripts", "getgc", function(f)
	local t = f()
	eq(type(t), "table")
	assert(#t > 0, "empty result")
end)
add("Scripts", "getgenv", function(f)
	local g = f()
	eq(type(g), "table")
	g.__WWW_TEST = 1
	local v = resolve("__WWW_TEST")
	g.__WWW_TEST = nil
	eq(v, 1, "global not visible to scripts")
end)
add("Scripts", "getloadedmodules", function(f) eq(type(f()), "table") end)
add("Scripts", "getrenv", function(f)
	local r = f()
	eq(type(r), "table")
	assert(r.print ~= nil, "missing roblox globals")
end)
add("Scripts", "getrunningscripts", function(f) eq(type(f()), "table") end)
add("Scripts", "getscriptbytecode")
add("Scripts", "getscripthash")
add("Scripts", "getscriptclosure", nil, { "getscriptfunction" })
add("Scripts", "getscripts", function(f) eq(type(f()), "table") end)
add("Scripts", "getsenv")

-- WebSocket
add("WebSocket", "WebSocket.connect")

-- Drawing
add("Drawing", "Drawing.new", function(f)
	local d = f("Square")
	assert(d ~= nil, "nothing returned")
	pcall(function() d:Remove() end)
end)
add("Drawing", "Drawing.Fonts", function(f) eq(type(f), "table") end)
add("Drawing", "cleardrawcache")
add("Drawing", "getrenderproperty", function(f)
	local d = need("Drawing.new")("Square")
	d.Visible = false
	local v = f(d, "Visible")
	pcall(function() d:Remove() end)
	eq(type(v), "boolean")
end)
add("Drawing", "setrenderproperty", function(f)
	local d = need("Drawing.new")("Square")
	f(d, "Visible", true)
	local v = d.Visible
	pcall(function() d:Remove() end)
	eq(v, true)
end)
add("Drawing", "isrenderobj", function(f)
	local d = need("Drawing.new")("Square")
	local v = f(d)
	pcall(function() d:Remove() end)
	eq(v, true)
end)

local function runTest(t)
	local f = resolve(t.name)
	if f == nil and t.alias then
		for _, a in ipairs(t.alias) do
			f = resolve(a)
			if f ~= nil then break end
		end
	end
	if f == nil then return { status = "missing", note = "not found" } end
	if not t.fn then return { status = "pass", note = "exists" } end
	local ok, res = pcall(t.fn, f)
	if not ok then return { status = "fail", note = (tostring(res):gsub("^.-:%d+:%s*", "")) } end
	if res == false then return { status = "fail", note = "unexpected result" } end
	return { status = "pass", note = "verified" }
end

---------------------------------------------------------------------
-- look & feel (change the colors here)
---------------------------------------------------------------------
local FONT = Enum.Font.Code

local C = {
	bg      = Color3.fromRGB(22, 20, 18),
	bar     = Color3.fromRGB(30, 27, 24),
	row     = Color3.fromRGB(27, 24, 22),
	hover   = Color3.fromRGB(46, 42, 37),
	line    = Color3.fromRGB(60, 55, 48),
	text    = Color3.fromRGB(224, 216, 200),
	muted   = Color3.fromRGB(135, 127, 113),
	pass    = Color3.fromRGB(140, 178, 110),
	fail    = Color3.fromRGB(221, 170, 77),
	missing = Color3.fromRGB(205, 95, 82),
}

local STATUS = {
	pass    = { tag = "PASS", color = C.pass },
	fail    = { tag = "FAIL", color = C.fail },
	missing = { tag = "MISS", color = C.missing },
}

local function hex(c)
	return string.format("#%02x%02x%02x",
		math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	o.Parent = parent
	return o
end

local function outline(o, color)
	return new("UIStroke", { Color = color or C.line, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end

local function rule(parent, pos, size)
	return new("Frame", { Position = pos, Size = size or UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.line, BorderSizePixel = 0 }, parent)
end

local function label(parent, props)
	local p = { BackgroundTransparency = 1, Font = FONT, TextSize = 13, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left }
	for k, v in pairs(props) do p[k] = v end
	return new("TextLabel", p, parent)
end

local function tween(o, t, props)
	TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local function hoverable(btn, base, over)
	btn.MouseEnter:Connect(function() tween(btn, 0.1, { BackgroundColor3 = over }) end)
	btn.MouseLeave:Connect(function() tween(btn, 0.1, { BackgroundColor3 = base }) end)
end

local function getParent()
	if gethui then
		local ok, h = pcall(gethui)
		if ok and h then return h end
	end
	local ok = pcall(function() return CoreGui.Name end)
	if ok then return CoreGui end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local parent = getParent()
local old = parent:FindFirstChild("WWW_sUNC")
if old then old:Destroy() end

local gui = new("ScreenGui", {
	Name = "WWW_sUNC", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
})

local W, H = 640, 440
local main = new("Frame", {
	Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(W, H), BackgroundColor3 = C.bg, BorderSizePixel = 0, ClipsDescendants = true,
}, gui)
new("UICorner", { CornerRadius = UDim.new(0, 3) }, main)
outline(main)

---------------------------------------------------------------------
-- title bar
---------------------------------------------------------------------
local top = new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = C.bar, BorderSizePixel = 0 }, main)
rule(top, UDim2.new(0, 0, 1, -1))

label(top, {
	Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0, 260, 1, 0), RichText = true,
	Text = ('WWW sUNC Checker  <font color="%s">v1.0</font>'):format(hex(C.muted)),
})

local execName = "unknown"
pcall(function()
	local n, v = identifyexecutor()
	execName = tostring(n) .. (v and (" " .. tostring(v)) or "")
end)
label(top, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -66, 0, 0), Size = UDim2.new(0, 280, 1, 0),
	TextSize = 12, TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Right,
	TextTruncate = Enum.TextTruncate.AtEnd, Text = execName,
})

local function windowButton(text, xOff, over)
	local b = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, xOff, 0, 0), Size = UDim2.fromOffset(30, 29),
		BackgroundColor3 = C.bar, BorderSizePixel = 0, AutoButtonColor = false, Text = text,
		Font = FONT, TextSize = 14, TextColor3 = C.muted,
	}, top)
	hoverable(b, C.bar, over)
	return b
end
local btnClose = windowButton("x", 0, Color3.fromRGB(120, 48, 42))
local btnMin   = windowButton("-", -30, C.hover)

---------------------------------------------------------------------
-- body
---------------------------------------------------------------------
local body = new("Frame", { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 1, -30), BackgroundTransparency = 1 }, main)

-- summary strip
local scoreLabel = label(body, {
	Position = UDim2.fromOffset(14, 6), Size = UDim2.fromOffset(92, 44), TextSize = 30, Text = "0%",
})
local barTrack = new("Frame", {
	Position = UDim2.fromOffset(112, 13), Size = UDim2.new(1, -126, 0, 10), BackgroundColor3 = C.row, BorderSizePixel = 0,
}, body)
outline(barTrack)
local segPass = new("Frame", { BackgroundColor3 = C.pass,    BorderSizePixel = 0, Size = UDim2.fromScale(0, 1) }, barTrack)
local segFail = new("Frame", { BackgroundColor3 = C.fail,    BorderSizePixel = 0, Size = UDim2.fromScale(0, 1) }, barTrack)
local segMiss = new("Frame", { BackgroundColor3 = C.missing, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1) }, barTrack)

local countsLabel = label(body, {
	Position = UDim2.fromOffset(112, 29), Size = UDim2.new(1, -126, 0, 20), TextSize = 12, RichText = true, Text = "",
})
rule(body, UDim2.fromOffset(0, 56))

-- tabs + search
local tabBar = new("Frame", { Position = UDim2.fromOffset(0, 57), Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1 }, body)
local tabList = new("Frame", { Size = UDim2.new(0, 420, 1, 0), BackgroundTransparency = 1 }, tabBar)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder }, tabList)

local searchBox = new("TextBox", {
	AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(170, 20),
	BackgroundColor3 = Color3.fromRGB(17, 16, 14), BorderSizePixel = 0, Text = "", PlaceholderText = "search...",
	PlaceholderColor3 = C.muted, TextColor3 = C.text, Font = FONT, TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
}, tabBar)
local searchStroke = outline(searchBox)
new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, searchBox)
searchBox.Focused:Connect(function() searchStroke.Color = C.muted end)
searchBox.FocusLost:Connect(function() searchStroke.Color = C.line end)
rule(body, UDim2.fromOffset(0, 85))

-- column header
local header = new("Frame", { Position = UDim2.fromOffset(0, 86), Size = UDim2.new(1, 0, 0, 20), BackgroundColor3 = C.bar, BorderSizePixel = 0 }, body)
local COL_STATUS, COL_NAME, COL_NOTE = 14, 70, 300
for _, c in ipairs({ { "STATUS", COL_STATUS }, { "FUNCTION", COL_NAME }, { "NOTE", COL_NOTE } }) do
	label(header, { Position = UDim2.fromOffset(c[2], 0), Size = UDim2.fromOffset(200, 20), TextSize = 11, TextColor3 = C.muted, Text = c[1] })
end
rule(body, UDim2.fromOffset(0, 106))

-- list
local list = new("ScrollingFrame", {
	Position = UDim2.fromOffset(0, 107), Size = UDim2.new(1, 0, 1, -143), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 4, ScrollBarImageColor3 = Color3.fromRGB(85, 79, 70),
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, body)
new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, list)

-- footer
local footer = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = C.bar, BorderSizePixel = 0 }, body)
rule(footer, UDim2.fromOffset(0, 0))
local statusLabel = label(footer, {
	Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -230, 1, 0), TextSize = 12, TextColor3 = C.muted,
	TextTruncate = Enum.TextTruncate.AtEnd, Text = "ready",
})

local function footButton(text, width, xOff)
	local b = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -xOff, 0.5, 0), Size = UDim2.fromOffset(width, 24),
		BackgroundColor3 = C.bar, BorderSizePixel = 0, AutoButtonColor = false, Text = text,
		Font = FONT, TextSize = 12, TextColor3 = C.text,
	}, footer)
	outline(b)
	hoverable(b, C.bar, C.hover)
	return b
end
local btnCopy = footButton("copy report", 110, 12)
local btnRun  = footButton("run", 80, 130)

---------------------------------------------------------------------
-- state + rendering
---------------------------------------------------------------------
local results, running = {}, false
local filter, query = "All", ""
local filterKey = { Passed = "pass", Failed = "fail", Missing = "missing" }

local function matches(r)
	if filter ~= "All" and r.status ~= filterKey[filter] then return false end
	if query ~= "" and not r.name:lower():find(query, 1, true) then return false end
	return true
end

local function render()
	for _, c in ipairs(list:GetChildren()) do
		if not c:IsA("UIListLayout") then c:Destroy() end
	end
	local order, shown = 0, 0
	for _, cat in ipairs(categories) do
		local items, total, passed = {}, 0, 0
		for _, r in ipairs(results) do
			if r.cat == cat then
				total += 1
				if r.status == "pass" then passed += 1 end
				if matches(r) then items[#items + 1] = r end
			end
		end
		if #items > 0 then
			order += 1
			label(list, {
				LayoutOrder = order, Size = UDim2.new(1, 0, 0, 26), TextSize = 12, TextColor3 = C.muted,
				TextYAlignment = Enum.TextYAlignment.Bottom, RichText = true,
				Text = ('-- <font color="%s">%s</font>  %d/%d'):format(hex(C.text), cat, passed, total),
			}).Position = UDim2.fromOffset(14, 0)
			for _, r in ipairs(items) do
				order += 1 shown += 1
				local st = STATUS[r.status]
				local row = new("Frame", {
					LayoutOrder = order, Size = UDim2.new(1, 0, 0, 22), BorderSizePixel = 0,
					BackgroundColor3 = C.row, BackgroundTransparency = (shown % 2 == 1) and 0 or 1,
				}, list)
				new("Frame", { Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = st.color, BorderSizePixel = 0 }, row)
				label(row, { Position = UDim2.fromOffset(COL_STATUS, 0), Size = UDim2.fromOffset(50, 22), TextSize = 12, TextColor3 = st.color, Text = st.tag })
				label(row, { Position = UDim2.fromOffset(COL_NAME, 0), Size = UDim2.fromOffset(224, 22), TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd, Text = r.name })
				label(row, { Position = UDim2.fromOffset(COL_NOTE, 0), Size = UDim2.new(1, -COL_NOTE - 20, 1, 0), TextSize = 12, TextColor3 = C.muted, TextTruncate = Enum.TextTruncate.AtEnd, Text = r.note })
			end
		end
	end
	if shown == 0 then
		label(list, {
			Size = UDim2.new(1, 0, 0, 60), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.muted,
			Text = #results == 0 and "no results yet" or "nothing matches",
		})
	end
end

-- tabs
local tabs = {}
local function styleTabs()
	for n, t in pairs(tabs) do
		local on = (n == filter)
		t.btn.TextColor3 = on and C.text or C.muted
		t.line.Visible = on
	end
end
for i, n in ipairs({ "All", "Passed", "Failed", "Missing" }) do
	local b = new("TextButton", {
		LayoutOrder = i, Size = UDim2.new(0, 104, 1, 0), BackgroundTransparency = 1, AutoButtonColor = false,
		Font = FONT, TextSize = 13, TextColor3 = C.muted, Text = n,
	}, tabList)
	local ul = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, 0), Size = UDim2.new(1, -20, 0, 2), BackgroundColor3 = C.text, BorderSizePixel = 0, Visible = false }, b)
	tabs[n] = { btn = b, line = ul }
	b.MouseButton1Click:Connect(function() filter = n styleTabs() render() end)
end
styleTabs()
searchBox:GetPropertyChangedSignal("Text"):Connect(function() query = searchBox.Text:lower() render() end)

---------------------------------------------------------------------
-- running
---------------------------------------------------------------------
local total = #tests

local function updateStats()
	local p, f, m = 0, 0, 0
	for _, r in ipairs(results) do
		if r.status == "pass" then p += 1 elseif r.status == "fail" then f += 1 else m += 1 end
	end
	segPass.Position, segPass.Size = UDim2.fromScale(0, 0),               UDim2.fromScale(p / total, 1)
	segFail.Position, segFail.Size = UDim2.fromScale(p / total, 0),       UDim2.fromScale(f / total, 1)
	segMiss.Position, segMiss.Size = UDim2.fromScale((p + f) / total, 0), UDim2.fromScale(m / total, 1)

	local pct = p / total
	scoreLabel.Text = math.floor(pct * 100 + 0.5) .. "%"
	countsLabel.Text = ('<font color="%s">%d</font> passed   <font color="%s">%d</font> failed   <font color="%s">%d</font> missing   <font color="%s">of %d</font>')
		:format(hex(C.pass), p, hex(C.fail), f, hex(C.missing), m, hex(C.muted), total)

	tabs.All.btn.Text     = ("All (%d)"):format(total)
	tabs.Passed.btn.Text  = ("Passed (%d)"):format(p)
	tabs.Failed.btn.Text  = ("Failed (%d)"):format(f)
	tabs.Missing.btn.Text = ("Missing (%d)"):format(m)
	return p, f, m, pct
end

local function run()
	if running then return end
	running, results = true, {}
	btnRun.Text = "running"
	scoreLabel.TextColor3 = C.text
	updateStats() render()

	task.spawn(function()
		for i, t in ipairs(tests) do
			statusLabel.Text = ("testing %s  (%d/%d)"):format(t.name, i, total)
			local r = runTest(t)
			r.cat, r.name = t.cat, t.name
			results[#results + 1] = r
			updateStats()
			if i % 10 == 0 then render() end
			if i % 3 == 0 then task.wait() end
		end
		local p, f, m, pct = updateStats()
		render()
		scoreLabel.TextColor3 = pct >= 0.9 and C.pass or (pct >= 0.6 and C.fail or C.missing)
		statusLabel.Text = ("done - %d passed, %d failed, %d missing"):format(p, f, m)
		btnRun.Text = "run again"
		running = false
	end)
end

local function buildReport()
	local p, f, m = 0, 0, 0
	local missingL, failedL = {}, {}
	for _, r in ipairs(results) do
		if r.status == "pass" then p += 1
		elseif r.status == "fail" then f += 1 failedL[#failedL + 1] = ("- %s (%s)"):format(r.name, r.note)
		else m += 1 missingL[#missingL + 1] = "- " .. r.name end
	end
	local out = {
		"WWW sUNC Checker",
		"Executor: " .. execName,
		("Score: %d%% (%d/%d)"):format(math.floor(p / math.max(total, 1) * 100 + 0.5), p, total),
		("Passed: %d | Failed: %d | Missing: %d"):format(p, f, m),
		"",
		"Missing:",
		#missingL > 0 and table.concat(missingL, "\n") or "- none",
		"",
		"Failed:",
		#failedL > 0 and table.concat(failedL, "\n") or "- none",
	}
	return table.concat(out, "\n")
end

btnRun.MouseButton1Click:Connect(run)
btnCopy.MouseButton1Click:Connect(function()
	if #results == 0 then return end
	local clip = resolve("setclipboard") or resolve("toclipboard")
	if clip then
		pcall(clip, buildReport())
		btnCopy.Text = "copied"
	else
		print(buildReport())
		btnCopy.Text = "see console"
	end
	task.delay(1.5, function() btnCopy.Text = "copy report" end)
end)

---------------------------------------------------------------------
-- window behaviour
---------------------------------------------------------------------
local conns = {}
local dragging, dragStart, startPos

top.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragging, dragStart, startPos = true, i.Position, main.Position
		i.Changed:Connect(function()
			if i.UserInputState == Enum.UserInputState.End then dragging = false end
		end)
	end
end)
conns[#conns + 1] = UIS.InputChanged:Connect(function(i)
	if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		local d = i.Position - dragStart
		main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
end)
conns[#conns + 1] = UIS.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then gui.Enabled = not gui.Enabled end
end)

local minimized = false
btnMin.MouseButton1Click:Connect(function()
	minimized = not minimized
	if minimized then
		body.Visible = false
		tween(main, 0.15, { Size = UDim2.fromOffset(W, 30) })
	else
		tween(main, 0.15, { Size = UDim2.fromOffset(W, H) })
		task.delay(0.1, function() body.Visible = true end)
	end
end)
btnClose.MouseButton1Click:Connect(function()
	for _, c in ipairs(conns) do c:Disconnect() end
	gui:Destroy()
end)

gui.Parent = parent
updateStats()
render()
run()