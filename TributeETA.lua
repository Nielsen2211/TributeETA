-- TributeETA: helps you farm Dire Maul tribute runs. It shows and reminds; it never plays for you.
-- Same style as CraftETA, GoldETA, LevelETA and TrackETA.
--
--  * A consumable bar (buffs with time left, items with counts) that you can click to use
--  * A checklist when you enter Dire Maul
--  * A reminder to talk to Captain Kromcrush before you open the tribute chest, and which Cho'Rush you got
--  * A run-by-run tracker: time, gold, loot, consumables used, deaths, Cho'Rush, split times
--  * A statistics window with every run, hover tooltips and details
local ADDON = ...
local PATH = "Interface\\AddOns\\TributeETA\\"
local TEX = PATH .. "Textures\\"
local F_SEMI = PATH .. "Fonts\\Inter-SemiBold.ttf"
local F_BOLD = PATH .. "Fonts\\Inter-Bold.ttf"
local DB

-- ---------------------------------------------------------------- data
local NPC = { GORDOK = 11501, CHORUSH = 14324, KROMCRUSH = 14325, KREEG = 14322, MIZZLE = 14353 }
local DM_INSTANCE = 429

-- what the bar watches. ids are tried first; names catch other ranks and versions.
local CONS = {
  { key = "oil", kind = "weapon", ids = { 20748, 20747, 20745 }, names = { "Brilliant Mana Oil", "Lesser Mana Oil", "Minor Mana Oil", "Mana Oil" }, short = "Oil" },
  { key = "mageblood", kind = "buff", ids = { 20007 }, names = { "Greater Mageblood", "Mageblood" }, auras = { "Mageblood", "Mana Regeneration" }, short = "MB" },
  { key = "food", kind = "food", title = "Spirit food", ids = {}, names = { "Smoothie", "Dumplings", "Herb Baked Egg", "Kaldorei Spider Kabob" }, auras = { "Well Fed" }, short = "Food" },
  { key = "stout", kind = "buff", ids = { 18284 }, names = { "Kreeg's Stout Beatdown" }, auras = { "Kreeg", "Stout" }, short = "Stout" },
  { key = "manapot", kind = "count", ids = { 13444 }, names = { "Major Mana Potion" }, need = 4, short = "MP" },
  { key = "invis", kind = "count", ids = { 9172, 3823 }, names = { "Invisibility Potion", "Lesser Invisibility Potion" }, need = 1, short = "Inv" },
  { key = "seaforium", kind = "count", ids = { 4398, 18594 }, names = { "Large Seaforium Charge", "Powerful Seaforium Charge" }, need = 1, short = "Sea" },
  { key = "grenade", kind = "count", ids = { 15993, 10562, 4390 }, names = { "Thorium Grenade", "Hi-Explosive Bomb", "Iron Grenade" }, need = 1, short = "Gr" },
  { key = "pet", kind = "pet", short = "Pet" },
}
local CONS_BY_KEY = {}
for _, c in ipairs(CONS) do CONS_BY_KEY[c.key] = c end

-- ---------------------------------------------------------------- language
local LOC = {
  en = {
    runs = "Runs", cons = "Consumables", loot = "Loot", settings = "Settings", today = "Today", week = "7 days", all = "All",
    tRuns = "RUNS", tAvg = "AVG. TIME", tGold = "GOLD", tNet = "NET", tPerHour = "NET / HOUR", tDeaths = "DEATHS",
    total = "%s total", best = "best %s", beforeCost = "before costs", perRun = "%s per run", bestHour = "best: %s/h", inRuns = "in %d of %d runs", noTribN = "+ %d failed",
    colStart = "START", colTime = "TIME", colGold = "GOLD", colUsed = "USED", colNet = "NET", colDead = "DIED", colItem = "BEST ITEM",
    legend = "Green time = faster than your average  ·  click a run for details", noRuns = "No tribute runs yet. Enter Dire Maul North and kill King Gordok.",
    run = "RUN %d", choRush = "Cho'Rush", deaths0 = "no deaths", deaths1 = "died once", deathsN = "died %d times", unknown = "unknown",
    splits = "SPLITS", sToGordok = "To King Gordok", sFight = "Gordok fight", sAfter = "Chest and out", lootH = "LOOT", usedH = "USED", net = "Net",
    goldMobs = "Gold looted", nothing = "Nothing", vsAvg = "%s vs. avg", clickMore = "Click for all details", notTribute = "No tribute (Gordok not killed)",
    consTitle = "CONSUMABLES IN THIS PERIOD", consPer = "per run", consCost = "cost", lootTitle = "BEST LOOT IN THIS PERIOD", times = "×%d",
    ready = "READY FOR TRIBUTE?", readyMissing = "READY FOR TRIBUTE?  ·  %d MISSING", freeID = "Fresh ID (reset if the groups are not where you expect)",
    bagSpace = "Free bag space", petOk = "Pet: out and alive", petMissing = "Pet: not out", have = "%d in bags", missing = "missing",
    kromTitle = "KING GORDOK IS DEAD", kromText = "Talk to Captain Kromcrush before you open the chest", kromSub = "Otherwise you lose one extra item.",
    kreeg = "Buy Kreeg's Stout Beatdown from Stomper Kreeg (%d left).",
    choMage = "Mage: the easy one. Just stay out of his spells.", choShaman = "Shaman: drains his mana and kills his totems; he heals King Gordok.",
    choPriest = "Priest: the hard one. Use the pillars against Mind Blast; he shields King Gordok.",
    barTipUse = "Click: use  ·  Right-click: settings", barTipActive = "Already active: double-click to use another", armed = "Click again to use another", active = "Active  ·  %s left", runsOut = "Runs out in %s", needUse = "Missing: use it before you go in",
    noneBags = "None in your bags", inBags = "%d in your bags", perRunUse = "Used per run", ahPrice = "Price", petHappy = "Happy", petOkS = "Out", petNone = "Not out", barSlots = "SHOW ON THE BAR", slotOn = "Shown on the bar", slotOff = "Hidden from the bar", slotClick = "Click to show or hide",
    small = "Tribute", thisRun = "This run", lastRun = "Last run", average = "Average", netHour = "Net / hour", todayN = "%d today",
    setBar = "Show the consumable bar", setBarAlways = "Show the bar everywhere (not only at Dire Maul)", setSmall = "Show the small window", setCheck = "Checklist at the Dire Maul entrance",
    setRemind = "Kromcrush and Cho'Rush reminders", setLock = "Lock windows", setMinimap = "Minimap button", setSea = "Own button for Large Seaforium Charge", seaTip = "Click: use  ·  Shift-drag: move  ·  Corner: resize  ·  Right-click: settings", setChat = "Run messages in chat", setVertical = "Bar goes down (vertical)", barSize = "Bar size", checkSize = "Checklist size", language = "Language: English", btnCheck = "Open checklist", btnReset = "Reset window positions", btnResetTip = "Moves the bar, the small window and this window back to where they started.", btnCheckTip = "Checks your bags and buffs before a run.", done = "Done",
    mmTip = "Left-click: statistics\nRight-click: settings\nDrag: move", hidden = "Hidden. Type /tribute to open it again.",
    help = "/tribute opens this window  ·  right-click an icon on the bar: settings",
    started = "Run %d started.", saved = "Run %d saved: %s, net %s.", resumed = "Run %d continues.", merged = "Same Dire Maul as run %d: it continues.",
    hourCount = "%d runs in the last hour", lockout = "Instance limit: you have entered %d in the last hour.",
  },
  da = {
    runs = "Runs", cons = "Consumables", loot = "Loot", settings = "Indstillinger", today = "I dag", week = "7 dage", all = "Alt",
    tRuns = "RUNS", tAvg = "GNS. TID", tGold = "GULD", tNet = "NETTO", tPerHour = "NETTO / TIME", tDeaths = "DØDSFALD",
    total = "%s i alt", best = "bedste %s", beforeCost = "før forbrug", perRun = "%s pr. run", bestHour = "bedst: %s/t", inRuns = "i %d af %d runs", noTribN = "+ %d fejlet",
    colStart = "START", colTime = "TID", colGold = "GULD", colUsed = "BRUGT", colNet = "NETTO", colDead = "DØD", colItem = "BEDSTE ITEM",
    legend = "Grøn tid = hurtigere end dit gennemsnit  ·  klik et run for detaljer", noRuns = "Ingen tribute-runs endnu. Gå ind i Dire Maul North og dræb King Gordok.",
    run = "RUN %d", choRush = "Cho'Rush", deaths0 = "ingen dødsfald", deaths1 = "døde 1 gang", deathsN = "døde %d gange", unknown = "ukendt",
    splits = "TIDER", sToGordok = "Til King Gordok", sFight = "Gordok-fight", sAfter = "Kiste og ud", lootH = "LOOT", usedH = "BRUGT", net = "Netto",
    goldMobs = "Guld lootet", nothing = "Intet", vsAvg = "%s vs. gns.", clickMore = "Klik for alle detaljer", notTribute = "Ingen tribute (Gordok ikke dræbt)",
    consTitle = "CONSUMABLES I PERIODEN", consPer = "pr. run", consCost = "pris", lootTitle = "BEDSTE LOOT I PERIODEN", times = "×%d",
    ready = "KLAR TIL TRIBUTE?", readyMissing = "KLAR TIL TRIBUTE?  ·  %d MANGLER", freeID = "Frisk ID (nulstil hvis grupperne ikke står rigtigt)",
    bagSpace = "Fri plads i tasken", petOk = "Pet: ude og i live", petMissing = "Pet: ikke ude", have = "%d i tasken", missing = "mangler",
    kromTitle = "KING GORDOK ER DØD", kromText = "Tal med Captain Kromcrush før du åbner kisten", kromSub = "Ellers mister du ét ekstra item.",
    kreeg = "Køb Kreeg's Stout Beatdown hos Stomper Kreeg (%d tilbage).",
    choMage = "Mage: den lette. Undgå bare hans spells.", choShaman = "Shaman: drain hans mana og dræb totems; han healer King Gordok.",
    choPriest = "Priest: den svære. Brug søjlerne mod Mind Blast; han shielder King Gordok.",
    barTipUse = "Klik: brug  ·  Højreklik: indstillinger", barTipActive = "Allerede aktiv: dobbeltklik for at bruge en ny", armed = "Klik igen for at bruge en ny", active = "Aktiv  ·  %s tilbage", runsOut = "Løber ud om %s", needUse = "Mangler: brug den før du går ind",
    noneBags = "Ingen i tasken", inBags = "%d i tasken", perRunUse = "Brugt pr. run", ahPrice = "Pris", petHappy = "Glad", petOkS = "Ude", petNone = "Ikke ude", barSlots = "VIS PÅ BAREN", slotOn = "Vises på baren", slotOff = "Skjult fra baren", slotClick = "Klik for at vise eller skjule",
    small = "Tribute", thisRun = "Dette run", lastRun = "Sidste run", average = "Gennemsnit", netHour = "Netto / time", todayN = "%d i dag",
    setBar = "Vis consumable-baren", setBarAlways = "Vis baren overalt (ikke kun ved Dire Maul)", setSmall = "Vis det lille vindue", setCheck = "Tjekliste ved indgangen til Dire Maul",
    setRemind = "Kromcrush- og Cho'Rush-påmindelser", setLock = "Lås vinduerne", setMinimap = "Minimap-knap", setSea = "Egen knap til Large Seaforium Charge", seaTip = "Klik: brug  ·  Shift-træk: flyt  ·  Hjørnet: størrelse  ·  Højreklik: indstillinger", setChat = "Run-beskeder i chatten", setVertical = "Baren går nedad (lodret)", barSize = "Barens størrelse", checkSize = "Tjeklistens størrelse", language = "Sprog: Dansk", btnCheck = "Åbn tjeklisten", btnReset = "Nulstil vinduernes placering", btnResetTip = "Flytter baren, det lille vindue og dette vindue tilbage til start.", btnCheckTip = "Tjekker taske og buffs før et run.", done = "Færdig",
    mmTip = "Venstreklik: statistik\nHøjreklik: indstillinger\nTræk: flyt", hidden = "Skjult. Skriv /tribute for at åbne den igen.",
    help = "/tribute åbner dette vindue  ·  højreklik et ikon på baren: indstillinger",
    started = "Run %d startet.", saved = "Run %d gemt: %s, netto %s.", resumed = "Run %d fortsætter.", merged = "Samme Dire Maul som run %d: det fortsætter.",
    hourCount = "%d runs den seneste time", lockout = "Instance-grænse: du er gået ind %d gange den seneste time.",
  },
}
local function T(k) return (LOC[(DB and DB.lang) or "en"] or LOC.en)[k] or LOC.en[k] or k end

local defaults = { lang = "en", bar = true, barAlways = false, small = true, check = true, remind = true, locked = false, minimap = true, seaBtn = true, mmAngle = 200, range = "today", page = "runs", pos = {} }

-- ---------------------------------------------------------------- helpers
local function secret(v) return type(issecretvalue) == "function" and issecretvalue(v) or false end
local function plain(v) if secret(v) then return nil end return v end
local function combat() return InCombatLockdown and InCombatLockdown() end
local function say(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffffd24aTributeETA|r: " .. msg) end
local function now() return time() end
-- run news (started, saved, continues): only in chat if you turn it on in settings
local function note(msg) if DB and DB.chat then say(msg) end end

local function npcID(guid)
  guid = plain(guid)
  if type(guid) ~= "string" then return nil end
  local kind, _, _, _, _, id = strsplit("-", guid)
  if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
end
-- A creature's GUID carries the id of the instance copy it lives in (the 5th part). After a
-- reset the copy is new, so the id changes: that tells one run from the next.
local DBG = { cleu = 0 }   -- for /tribute debug
local function zoneOf(guid)
  guid = plain(guid)
  if type(guid) ~= "string" then return nil end
  local kind, _, _, _, zone = strsplit("-", guid)
  if kind == "Creature" or kind == "Vehicle" then
    zone = tonumber(zone)
    if zone and zone > 0 then return zone end
  end
end
local function unitNpc(unit)
  local ok, g = pcall(UnitGUID, unit)
  if ok then return npcID(g) end
end

local function money(c, short)
  c = math.floor(c or 0)
  local neg = c < 0
  c = math.abs(c)
  local g, s = math.floor(c / 10000), math.floor(c / 100) % 100
  local txt
  if c == 0 then txt = "0g"
  elseif short or g >= 100 then txt = (g > 0 and (BreakUpLargeNumbers and BreakUpLargeNumbers(g) or g) .. "g") or (s .. "s")
  elseif g > 0 then txt = g .. "g " .. s .. "s"
  else txt = s .. "s" end
  return (neg and "-" or "") .. txt
end
local function dur(sec)
  if not sec or sec < 0 then return "-" end
  sec = math.floor(sec)
  local h, m, s = math.floor(sec / 3600), math.floor(sec / 60) % 60, sec % 60
  if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
  return string.format("%d:%02d", m, s)
end
local function longDur(sec)
  sec = math.floor(sec or 0)
  local h, m = math.floor(sec / 3600), math.floor(sec / 60) % 60
  if h > 0 then return h .. ((DB and DB.lang == "da") and "t " or "h ") .. m .. "m" end
  return m .. "m"
end
local function cap(s) return (s:lower():gsub("^%l", string.upper)) end
local function hex(r, g, b) return string.format("|cff%02x%02x%02x", r * 255, g * 255, b * 255) end
local C = {
  gold = { 1, 0.82, 0.29 }, text = { 0.91, 0.92, 0.94 }, muted = { 0.66, 0.68, 0.73 }, dim = { 0.54, 0.56, 0.6 }, faint = { 0.36, 0.38, 0.44 },
  green = { 0.36, 0.84, 0.49 }, red = { 1, 0.54, 0.48 }, blue = { 0.31, 0.64, 1 },
  bg = { 0.043, 0.047, 0.063 }, card = { 0.086, 0.094, 0.122 }, cardEdge = { 0.137, 0.149, 0.184 }, goldEdge = { 0.43, 0.35, 0.13 }, sel = { 0.11, 0.12, 0.157 },
}
local function qualityColor(q)
  if q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q] then local c = ITEM_QUALITY_COLORS[q]; return c.r, c.g, c.b end
  return 0.91, 0.92, 0.94
end

local function itemName(id)
  if not id then return nil end
  local ok, n = pcall(function() return C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id) or (GetItemInfo and GetItemInfo(id)) end)
  if ok and type(n) == "string" then return n end
end
local function itemIcon(id)
  local ok, t = pcall(function() return C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id) or (GetItemIcon and GetItemIcon(id)) end)
  if ok then return t end
end
local function itemInfo(link)
  local ok, name, _, q, _, _, _, _, _, _, icon, sell, _, _, bind = pcall(function()
    if C_Item and C_Item.GetItemInfo then return C_Item.GetItemInfo(link) end
    return GetItemInfo(link)
  end)
  if ok then return name, q, icon, sell, bind end
end

-- price of one item: auction house (Auctionator or TSM) when you have them, otherwise what a vendor pays
local function price(link)
  if not link then return 0 end
  local _, _, _, sell, bind = itemInfo(link)
  local id = type(link) == "number" and link or tonumber(tostring(link):match("item:(%d+)"))
  if bind ~= 1 then
    local ok, p = pcall(function()
      if Auctionator and Auctionator.API and Auctionator.API.v1 then
        if type(link) == "string" and Auctionator.API.v1.GetAuctionPriceByItemLink then
          local v = Auctionator.API.v1.GetAuctionPriceByItemLink(ADDON, link); if v then return v end
        end
        if id and Auctionator.API.v1.GetAuctionPriceByItemID then return Auctionator.API.v1.GetAuctionPriceByItemID(ADDON, id) end
      end
      if TSM_API and TSM_API.GetCustomPriceValue and id then return TSM_API.GetCustomPriceValue("dbmarket", "i:" .. id) end
    end)
    if ok and type(p) == "number" and p > 0 then return p end
  end
  return sell or 0
end

-- ---------------------------------------------------------------- bags and buffs
local BAG = { count = {}, item = {}, free = 0 }
local function consFor(itemID, name)
  for _, c in ipairs(CONS) do
    if c.ids then for _, i in ipairs(c.ids) do if i == itemID then return c end end end
  end
  if name then
    for _, c in ipairs(CONS) do
      if c.names then for _, n in ipairs(c.names) do if name:find(n, 1, true) then return c end end end
    end
  end
end
local function scanBags()
  local count, item, free = {}, {}, 0
  local last = (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4)
  for bag = 0, last do
    local n = C_Container and C_Container.GetContainerNumSlots(bag) or 0
    local f = C_Container and C_Container.GetContainerNumFreeSlots and C_Container.GetContainerNumFreeSlots(bag)
    if type(f) == "number" then free = free + f end
    for slot = 1, n do
      local info = C_Container.GetContainerItemInfo(bag, slot)
      if info and info.itemID then
        local name = itemName(info.itemID) or (info.hyperlink and info.hyperlink:match("%[(.-)%]"))
        local c = consFor(info.itemID, name)
        if c then
          count[c.key] = (count[c.key] or 0) + (info.stackCount or 1)
          item[c.key] = item[c.key] or info.itemID
        end
      end
    end
  end
  BAG.count, BAG.item, BAG.free = count, item, free
end

local function auras()
  local list = {}
  for i = 1, 40 do
    local ok, a = pcall(function()
      if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then return C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL") end
      local name, _, _, _, _, exp = UnitBuff("player", i)
      return name and { name = name, expirationTime = exp }
    end)
    if not ok or not a then break end
    local n, e = plain(a.name), plain(a.expirationTime)
    if type(n) == "string" then list[#list + 1] = { name = n, exp = type(e) == "number" and e or 0 } end
  end
  return list
end
local function spellOf(itemID)
  if not itemID then return nil end
  local ok, n = pcall(function()
    if C_Item and C_Item.GetItemSpell then return C_Item.GetItemSpell(itemID) end
    return GetItemSpell(itemID)
  end)
  if ok and type(n) == "string" then return n end
end

-- status of one bar slot: state ok / low / miss, a short text, seconds left
local function slotState(c, list)
  local have = BAG.count[c.key] or 0
  if c.kind == "pet" then
    if not UnitExists("pet") or UnitIsDead("pet") then return "miss", T("petNone") end
    local hap = GetPetHappiness and GetPetHappiness()
    if hap == 1 then return "miss", "1/3" elseif hap == 2 then return "low", "2/3" end
    return "ok", T("petHappy")
  end
  if c.kind == "count" then
    if have == 0 then return "miss", "0" end
    if have < (c.need or 1) then return "low", tostring(have) end
    return "ok", tostring(have)
  end
  local left
  if c.kind == "weapon" then
    local ok, has, exp = pcall(GetWeaponEnchantInfo)
    if ok and plain(has) and type(plain(exp)) == "number" then left = exp / 1000 end
  else
    local spell = spellOf(BAG.item[c.key])
    for _, a in ipairs(list) do
      local hit = spell and a.name == spell
      if not hit and c.auras then for _, k in ipairs(c.auras) do if a.name:find(k, 1, true) then hit = true break end end end
      if hit then left = a.exp > 0 and (a.exp - GetTime()) or 3600 break end
    end
  end
  if left and left > 0 then
    if left < 300 then return "low", dur(left), left end
    return "ok", left >= 3600 and "60m+" or dur(left), left
  end
  return "miss", T("missing")
end

-- ---------------------------------------------------------------- run tracking
local RUN -- the active run (also in DB.active, so it survives /reload and logout)
local function inDM()
  local ok, name, kind, _, _, _, _, _, id = pcall(GetInstanceInfo)
  if not ok then return false end
  return kind == "party" and (id == DM_INSTANCE or (type(name) == "string" and name:find("Dire Maul", 1, true) ~= nil))
end
-- outside, at the Dire Maul ruins in Feralas: the place to buff up before you go in
local OUTSIDE = { "Dire Maul", "The Maul", "Broken Commons", "Gordok's Seat" }
local function atEntrance()
  if inDM() then return false end
  local ok, sub = pcall(GetSubZoneText)
  sub = ok and plain(sub)
  if type(sub) ~= "string" or sub == "" then return false end
  for _, n in ipairs(OUTSIDE) do if sub:find(n, 1, true) then return true end end
  return false
end
local function nearDM() return inDM() or atEntrance() end

local refreshAll -- set below
local Alert, CheckList -- reminder and checklist frames, set below
local LOOT_PATTERNS

local function newRun()
  local n = (DB.count or 0) + 1
  DB.count = n
  -- v: the run's data version, so later features know what an old run has
  RUN = { v = 2, n = n, start = now(), last = now(), money = 0, gold0 = GetMoney(), lootValue = 0, items = {}, used = {}, usedCost = {}, cost = 0, deaths = 0, petDeaths = 0,
    level = UnitLevel("player"), class = select(2, UnitClass("player")) }
  DB.active = RUN
  scanBags()
  RUN.snap = {}
  for k, v in pairs(BAG.count) do RUN.snap[k] = v end
  note(T("started"):format(n))
  -- instance limit: count the runs that started in the last hour
  local h = 0
  for _, r in ipairs(DB.runs) do if r.start and now() - r.start < 3600 then h = h + 1 end end
  if h >= 4 and UIErrorsFrame then UIErrorsFrame:AddMessage(T("lockout"):format(h + 1), 1, 0.82, 0.29) end
end

local function finishRun()
  if not RUN then return end
  local r = RUN
  RUN, DB.active = nil, nil
  r["end"] = r.last or now()
  r.duration = r["end"] - r.start
  if r.duration < 120 and not r.kill then return end -- just walked in and out
  r.tribute = r.kill ~= nil
  table.sort(r.items, function(a, b) return (a.value or 0) > (b.value or 0) end)   -- every item is kept
  r.snap = nil
  r.net = (r.money or 0) + (r.lootValue or 0) - (r.cost or 0)
  table.insert(DB.runs, 1, r)
  while #DB.runs > 5000 do table.remove(DB.runs) end   -- years of runs; only the very oldest go
  if r.tribute then note(T("saved"):format(r.n, dur(r.duration), money(r.net, true))) end
  if refreshAll then refreshAll() end
end

local function onLoot(msg)
  if not RUN then return end
  msg = plain(msg)
  if type(msg) ~= "string" then return end
  local link, n
  for _, pat in ipairs(LOOT_PATTERNS or {}) do
    local a, b = msg:match(pat)
    if a then link, n = a, tonumber(b) or 1 break end
  end
  if not link then return end
  local name, q, icon = itemInfo(link)
  local value = price(link) * n
  RUN.lootValue = (RUN.lootValue or 0) + value
  local chest = RUN.kill ~= nil
  -- merge stacks of the same item
  for _, it in ipairs(RUN.items) do
    if it.link == link then it.count = it.count + n; it.value = it.value + value; return end
  end
  table.insert(RUN.items, { link = link, name = name or link:match("%[(.-)%]"), q = q, icon = icon, count = n, value = value, chest = chest })
end
local function makePattern(s)
  if not s then return nil end
  s = s:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
  s = s:gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
  return "^" .. s .. "$"
end
local function buildPatterns()
  local P = {}
  for _, g in ipairs({ "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_PUSHED_SELF_MULTIPLE", "LOOT_ITEM_SELF", "LOOT_ITEM_PUSHED_SELF" }) do
    local p = makePattern(_G[g]); if p then P[#P + 1] = p end
  end
  LOOT_PATTERNS = P
end

local function classify(spell)
  if type(spell) ~= "string" then return nil end
  local s = spell:lower()
  if s:find("totem") or s:find("healing wave") or s:find("lightning") or s:find("shock") or s:find("chain heal") then return "Shaman" end
  if s:find("mind blast") or s:find("shield") or s:find("heal") or s:find("renew") or s:find("psychic") or s:find("shadow word") or s:find("smite") then return "Priest" end
  if s:find("fire") or s:find("frost") or s:find("arcane") or s:find("blast wave") or s:find("polymorph") or s:find("cone of cold") or s:find("blizzard") then return "Mage" end
end
local function setCho(kind)
  if not RUN or not kind or RUN.cho then return end
  RUN.cho = kind
  if DB.remind and Alert then Alert:ShowCho(kind) end
end
local function gordokPulled() if RUN and not RUN.pull then RUN.pull = now() end end
local function gordokDied()
  if not RUN or RUN.kill then return end
  RUN.kill = now()
  if not RUN.pull then RUN.pull = RUN.kill end
  if DB.remind and Alert then Alert:ShowKrom() end
end

-- the run saved last was in this same instance copy: it was one run, cut in two
local function mergeLast(last)
  local r = RUN
  if DB.count == r.n then DB.count = DB.count - 1 end   -- the number the new run took goes back
  r.start, r.n = last.start, last.n
  for _, k in ipairs({ "money", "lootValue", "cost", "deaths", "petDeaths" }) do r[k] = (r[k] or 0) + (last[k] or 0) end
  for k, v in pairs(last.used or {}) do r.used[k] = (r.used[k] or 0) + v end
  r.usedCost = r.usedCost or {}
  for k, v in pairs(last.usedCost or {}) do r.usedCost[k] = (r.usedCost[k] or 0) + v end
  for _, it in ipairs(last.items or {}) do
    local found
    for _, mine in ipairs(r.items) do if mine.link == it.link then mine.count = mine.count + it.count; mine.value = mine.value + it.value; found = true break end end
    if not found then table.insert(r.items, it) end
  end
  for _, k in ipairs({ "pull", "kill", "cho", "krom" }) do if r[k] == nil then r[k] = last[k] end end
  table.remove(DB.runs, 1)
  note(T("merged"):format(r.n))
end
local zoneSeen, zoneSeenN = nil, 0
local function noteZone(guid)
  if not RUN or not inDM() then return end
  local z = zoneOf(guid)
  if not z then return end
  -- the same id twice in a row before we trust it (a stray GUID can come from elsewhere)
  if z == zoneSeen then zoneSeenN = zoneSeenN + 1 else zoneSeen, zoneSeenN = z, 1 end
  if zoneSeenN < 2 then return end
  if not RUN.zone then
    RUN.zone = z
    local last = DB.runs[1]
    if last and last.zone == z and now() - (last["end"] or 0) < 3600 then mergeLast(last) end
  elseif RUN.zone ~= z and RUN.back then
    -- you went out and came back into a new copy (a reset we did not see): a new run
    finishRun()
    newRun()
    RUN.zone = z
  end
  if RUN then RUN.back = nil end
end

-- looks at the units the game lets us see: target, focus, mouseover, boss frames and nameplates
local function scanUnits()
  if not RUN then return end
  local units = { "target", "focus", "mouseover", "boss1", "boss2" }
  if C_NamePlate and C_NamePlate.GetNamePlates then
    local ok, plates = pcall(C_NamePlate.GetNamePlates)
    if ok and plates then for _, p in ipairs(plates) do local u = p.namePlateUnitToken or (p.UnitFrame and p.UnitFrame.unit); if u then units[#units + 1] = u end end end
  end
  for _, u in ipairs(units) do
    if UnitExists(u) then
      local okG, g = pcall(UnitGUID, u)
      if okG then noteZone(g) end
      local id = unitNpc(u)
      if id == NPC.GORDOK then
        local ok1, dead = pcall(UnitIsDead, u)
        local ok2, fight = pcall(UnitAffectingCombat, u)
        if ok1 and plain(dead) == true then gordokDied()
        elseif ok2 and plain(fight) == true then gordokPulled() end
      end
    end
  end
  -- pet deaths
  local petDead = UnitExists("pet") and UnitIsDead("pet")
  if petDead and not RUN.petWasDead then RUN.petDeaths = (RUN.petDeaths or 0) + 1 end
  RUN.petWasDead = petDead or nil
end

local function bagChanged()
  scanBags()
  if not RUN then return end
  RUN.snap = RUN.snap or {}
  for _, c in ipairs(CONS) do
    if c.kind ~= "pet" then
      local before, after = RUN.snap[c.key] or 0, BAG.count[c.key] or 0
      if after < before then
        local used = before - after
        RUN.used[c.key] = (RUN.used[c.key] or 0) + used
        local p = price(BAG.item[c.key] or (c.ids and c.ids[1])) * used
        RUN.cost = (RUN.cost or 0) + p
        RUN.usedCost = RUN.usedCost or {}
        RUN.usedCost[c.key] = (RUN.usedCost[c.key] or 0) + p
      end
      RUN.snap[c.key] = after
    end
  end
end

local function checkZone()
  local inside = inDM()
  if inside then
    if RUN then
      if RUN.away or (RUN.out and now() - RUN.out > 20) then note(T("resumed"):format(RUN.n)) end
      if RUN.out then RUN.back = true end
      RUN.away, RUN.out = nil, nil
    else
      newRun()
      if DB.check and CheckList and now() - (DB.checkShown or 0) > 900 then C_Timer.After(1.5, function() CheckList:Open() end) end
    end
    RUN.last = now()
  elseif atEntrance() and not RUN then
    if DB.check and CheckList and now() - (DB.checkShown or 0) > 900 then C_Timer.After(0.5, function() CheckList:Open() end) end
  elseif RUN then
    -- outside: dead and running back, or a short trip out (or the game briefly not saying
    -- "Dire Maul" while zoning) - the run waits. It ends on an instance reset, or when you
    -- stay out: 5 minutes alive, 20 minutes dead.
    if UnitIsDeadOrGhost("player") then RUN.away = true end
    RUN.out = RUN.out or now()
  end
  if refreshAll then refreshAll() end
end

-- ---------------------------------------------------------------- stats
local function inRange(r)
  if DB.range == "all" then return true end
  if DB.range == "week" then return now() - r.start < 7 * 86400 end
  return date("%Y%m%d", r.start) == date("%Y%m%d")
end
local function stats()
  local S = { runs = 0, time = 0, gold = 0, net = 0, cost = 0, deaths = 0, deathRuns = 0, best = nil, bestHour = 0, list = {}, used = {}, loot = {} }
  for _, r in ipairs(DB.runs) do
    if inRange(r) then
      S.list[#S.list + 1] = r
      S.all = (S.all or 0) + 1
      S.allDeaths = (S.allDeaths or 0) + (r.deaths or 0)
      if (r.deaths or 0) > 0 then S.allDeathRuns = (S.allDeathRuns or 0) + 1 end
      if r.tribute then
        S.runs = S.runs + 1
        S.time = S.time + r.duration
        S.gold = S.gold + (r.money or 0) + (r.lootValue or 0)
        S.cost = S.cost + (r.cost or 0)
        S.net = S.net + (r.net or 0)
        S.deaths = S.deaths + (r.deaths or 0)
        if (r.deaths or 0) > 0 then S.deathRuns = S.deathRuns + 1 end
        if not S.best or r.duration < S.best then S.best = r.duration end
        local ph = r.duration > 0 and (r.net or 0) / r.duration * 3600 or 0
        if ph > S.bestHour then S.bestHour = ph end
        for k, v in pairs(r.used or {}) do S.used[k] = (S.used[k] or 0) + v end
        for _, it in ipairs(r.items or {}) do
          local L = S.loot[it.link]
          if not L then L = { link = it.link, name = it.name, q = it.q, icon = it.icon, count = 0, value = 0, times = 0 }; S.loot[it.link] = L end
          L.count = L.count + it.count; L.value = L.value + it.value; L.times = L.times + 1
        end
      end
    end
  end
  S.avg = S.runs > 0 and S.time / S.runs or nil
  S.perHour = S.time > 0 and S.net / S.time * 3600 or 0
  return S
end

-- ---------------------------------------------------------------- UI building blocks
local function fs(parent, font, size, color)
  local t = parent:CreateFontString(nil, "OVERLAY")
  t:SetFont(font or F_SEMI, size or 12, ""); t:SetShadowOffset(0, 0)
  if t.SetWordWrap then t:SetWordWrap(false) end
  local c = color or C.text
  t:SetTextColor(c[1], c[2], c[3])
  t:SetJustifyH("LEFT")
  return t
end
-- the ETA panel, cut in nine: the rounded corners keep their shape at any window size
local function skin(frame)
  local TW, TH, PW, PH, R, S = 1024, 64, 520, 40, 16, 0.5
  local function part(name, l, r)
    local t = frame:CreateTexture(nil, "BACKGROUND")
    t:SetTexture(TEX .. name); t:SetTexCoord(l / TW, r / TW, 0, PH / TH)
    return t
  end
  local h, c = PH * S, R * S
  local tl = part("PanelTop", 0, R); tl:SetSize(c, h); tl:SetPoint("TOPLEFT")
  local tr = part("PanelTop", PW - R, PW); tr:SetSize(c, h); tr:SetPoint("TOPRIGHT")
  local tm = part("PanelTop", R, PW - R); tm:SetPoint("TOPLEFT", tl, "TOPRIGHT"); tm:SetPoint("BOTTOMRIGHT", tr, "BOTTOMLEFT")
  local bl = part("PanelBottom", 0, R); bl:SetSize(c, h); bl:SetPoint("BOTTOMLEFT")
  local br = part("PanelBottom", PW - R, PW); br:SetSize(c, h); br:SetPoint("BOTTOMRIGHT")
  local bm = part("PanelBottom", R, PW - R); bm:SetPoint("TOPLEFT", bl, "TOPRIGHT"); bm:SetPoint("BOTTOMRIGHT", br, "BOTTOMLEFT")
  local mid = part("PanelMid", 0, PW); mid:SetPoint("TOPLEFT", tl, "BOTTOMLEFT"); mid:SetPoint("BOTTOMRIGHT", br, "TOPRIGHT")
end
-- one corner shape for every card and button: Round.tga (fill) or RoundLine.tga (thin edge), cut in nine
local ROUND = { { 0, .25, 0, .25 }, { .75, 1, 0, .25 }, { 0, .25, .75, 1 }, { .75, 1, .75, 1 }, { .25, .75, 0, .25 }, { .25, .75, .75, 1 }, { 0, .25, .25, .75 }, { .75, 1, .25, .75 }, { .25, .75, .25, .75 } }
local function round(parent, layer, line, radius)
  local box = parent:CreateTexture(nil, layer or "BACKGROUND")
  local p = {}
  for i, c in ipairs(ROUND) do
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    t:SetTexture(TEX .. (line and "RoundLine" or "Round")); t:SetTexCoord(c[1], c[2], c[3], c[4]); p[i] = t
  end
  local tl, tr, bl, br, top, bot, left, right, mid = unpack(p)
  tl:SetPoint("TOPLEFT", box); tr:SetPoint("TOPRIGHT", box); bl:SetPoint("BOTTOMLEFT", box); br:SetPoint("BOTTOMRIGHT", box)
  top:SetPoint("TOPLEFT", tl, "TOPRIGHT"); top:SetPoint("BOTTOMRIGHT", tr, "BOTTOMLEFT")
  bot:SetPoint("TOPLEFT", bl, "TOPRIGHT"); bot:SetPoint("BOTTOMRIGHT", br, "BOTTOMLEFT")
  left:SetPoint("TOPLEFT", tl, "BOTTOMLEFT"); left:SetPoint("BOTTOMRIGHT", bl, "TOPRIGHT")
  right:SetPoint("TOPLEFT", tr, "BOTTOMLEFT"); right:SetPoint("BOTTOMRIGHT", br, "TOPRIGHT")
  mid:SetPoint("TOPLEFT", tl, "BOTTOMRIGHT"); mid:SetPoint("BOTTOMRIGHT", br, "TOPLEFT")
  for i = 1, 4 do p[i]:SetSize(radius or 6, radius or 6) end
  local o = { box = box, parts = p }
  function o:SetColorTexture(r, g, b, a) for _, t in ipairs(p) do t:SetVertexColor(r, g, b, a or 1) end end
  function o:SetAllPoints(...) box:SetAllPoints(...) end
  function o:SetPoint(...) box:SetPoint(...) end
  function o:Show() for _, t in ipairs(p) do t:Show() end end
  function o:Hide() for _, t in ipairs(p) do t:Hide() end end
  function o:SetShown(v) if v then o:Show() else o:Hide() end end
  o:SetAllPoints(parent)
  return o
end
local function edges(f, c, layer, size)
  size = size or 1
  local t = {}
  for k = 1, 4 do local e = f:CreateTexture(nil, layer or "BORDER"); e:SetColorTexture(c[1], c[2], c[3], c[4] or 1); t[k] = e end
  t[1]:SetPoint("TOPLEFT"); t[1]:SetPoint("TOPRIGHT"); t[1]:SetHeight(size)
  t[2]:SetPoint("BOTTOMLEFT"); t[2]:SetPoint("BOTTOMRIGHT"); t[2]:SetHeight(size)
  t[3]:SetPoint("TOPLEFT"); t[3]:SetPoint("BOTTOMLEFT"); t[3]:SetWidth(size)
  t[4]:SetPoint("TOPRIGHT"); t[4]:SetPoint("BOTTOMRIGHT"); t[4]:SetWidth(size)
  f.edges = t
  function f:SetEdge(col) for _, e in ipairs(self.edges) do e:SetColorTexture(col[1], col[2], col[3], col[4] or 1) end end
  return t
end
local function card(parent, edge)
  local f = CreateFrame("Frame", nil, parent)
  f.bg = round(f, "BACKGROUND"); f.bg:SetColorTexture(C.card[1], C.card[2], C.card[3], 1)
  f.line = round(f, "BORDER", true)
  local e = edge or C.cardEdge
  f.line:SetColorTexture(e[1], e[2], e[3], 1)
  function f:SetEdge(col) self.line:SetColorTexture(col[1], col[2], col[3], col[4] or 1) end
  return f
end
local function label(parent, text, color)
  local t = fs(parent, F_BOLD, 10, color or C.dim)
  t:SetText(text)
  return t
end
local function logo(parent, size, text)
  local t = fs(parent, F_BOLD, size or 15)
  t:SetText((text or "Tribute") .. "|cffffd24aETA|r")
  local line = parent:CreateTexture(nil, "ARTWORK")
  line:SetSize(22, 2); line:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -5)
  line:SetColorTexture(1, 0.8, 0.35, 0.9)
  t.line = line
  return t
end
local function closeButton(parent, onClick)
  local b = CreateFrame("Button", nil, parent); b:SetSize(20, 20)
  local x = fs(b, F_BOLD, 16, C.dim); x:SetPoint("CENTER"); x:SetText("×")
  b:SetScript("OnEnter", function() x:SetTextColor(1, 1, 1) end)
  b:SetScript("OnLeave", function() x:SetTextColor(C.dim[1], C.dim[2], C.dim[3]) end)
  b:SetScript("OnClick", onClick)
  return b
end
local function movable(f, key, secure)
  f:SetMovable(true); f:EnableMouse(true); f:SetClampedToScreen(true); f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function(self) if not DB.locked and not (secure and combat()) then self:StartMoving() end end)
  f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local l, t = self:GetLeft(), self:GetTop()
    if l and t then DB.pos[key] = { l, t }; self:ClearAllPoints(); self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t) end
  end)
end
local function place(f, key, ...)
  f:ClearAllPoints()
  local p = DB.pos[key]
  if p then f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p[1], p[2]) else f:SetPoint(...) end
end
local function applyScale(f, key, sc)
  sc = sc or 1
  local old = f:GetScale()
  if math.abs(old - sc) < 0.001 then return end
  local l, t = f:GetLeft(), f:GetTop()
  f:SetScale(sc)
  if l and t and DB.pos[key] then
    l, t = l * old / sc, t * old / sc
    DB.pos[key] = { l, t }
    f:ClearAllPoints(); f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
  end
end
local function bar4(parent, w)
  local track = parent:CreateTexture(nil, "ARTWORK"); track:SetHeight(4); track:SetWidth(w); track:SetColorTexture(0.15, 0.16, 0.2, 1)
  local fill = parent:CreateTexture(nil, "OVERLAY"); fill:SetHeight(4); fill:SetPoint("LEFT", track, "LEFT"); fill:SetColorTexture(1, 0.82, 0.29, 1)
  track.fill = fill
  function track:Set(frac, col) fill:SetWidth(math.max(1, w * math.min(1, math.max(0, frac or 0)))); col = col or C.gold; fill:SetColorTexture(col[1], col[2], col[3], 1) end
  return track
end

-- nice tooltips: our own dark card, same look as the windows
local Tip = CreateFrame("Frame", "TributeETATooltip", UIParent)
Tip:SetFrameStrata("TOOLTIP"); Tip:Hide(); Tip:SetClampedToScreen(true)
do
  local bg = round(Tip, "BACKGROUND"); bg:SetColorTexture(C.bg[1], C.bg[2], C.bg[3], 0.97)
  local line = round(Tip, "BORDER", true); line:SetColorTexture(0.23, 0.24, 0.29, 1)
  Tip.lines = {}
end
function Tip:Begin(owner, anchor)
  self.owner, self.n, self.w = owner, 0, 160
  self:ClearAllPoints()
  if anchor == "RIGHT" then self:SetPoint("TOPLEFT", owner, "TOPRIGHT", 8, 0)
  elseif anchor == "TOP" then self:SetPoint("BOTTOM", owner, "TOP", 0, 8)
  else self:SetPoint("TOP", owner, "BOTTOM", 0, -8) end
  for _, l in pairs(self.lines) do l.left:Hide(); l.right:Hide() end
end
function Tip:Line(left, lc, right, rc, font, size)
  self.n = self.n + 1
  local l = self.lines[self.n]
  if not l then
    l = { left = fs(self, F_SEMI, 12), right = fs(self, F_SEMI, 12) }
    l.right:SetJustifyH("RIGHT")
    self.lines[self.n] = l
  end
  l.left:SetFont(font or F_SEMI, size or 12, ""); l.right:SetFont(F_SEMI, 12, "")
  lc, rc = lc or C.text, rc or C.text
  l.left:SetText(left or ""); l.left:SetTextColor(lc[1], lc[2], lc[3]); l.left:Show()
  l.right:SetText(right or ""); l.right:SetTextColor(rc[1], rc[2], rc[3]); l.right:SetShown(right ~= nil)
  local w = l.left:GetStringWidth() + (right and (l.right:GetStringWidth() + 24) or 0)
  if w > self.w then self.w = w end
end
function Tip:Done()
  local y = -10
  for i = 1, self.n do
    local l = self.lines[i]
    l.left:ClearAllPoints(); l.left:SetPoint("TOPLEFT", 12, y)
    l.right:ClearAllPoints(); l.right:SetPoint("TOPRIGHT", -12, y)
    y = y - (select(2, l.left:GetFont()) or 12) - 6
  end
  self:SetSize(math.min(360, self.w + 24), -y + 6)
  self:Show()
end
local function hideTip() Tip:Hide() end

-- ---------------------------------------------------------------- main window
local Main = CreateFrame("Frame", "TributeETAFrame", UIParent)
Main:SetSize(820, 520); Main:SetFrameStrata("HIGH"); Main:Hide()
skin(Main)
tinsert(UISpecialFrames, "TributeETAFrame")
Main:SetScript("OnShow", function() if refreshAll then refreshAll() end end)

local NAVW = 160
local navLogo = logo(Main); navLogo:SetPoint("TOPLEFT", 24, -22)
local navLine = Main:CreateTexture(nil, "ARTWORK"); navLine:SetColorTexture(0.12, 0.13, 0.17, 1); navLine:SetWidth(1)
navLine:SetPoint("TOPLEFT", NAVW, -10); navLine:SetPoint("BOTTOMLEFT", NAVW, 10)
local navButtons = {}
local function navButton(key, text, y)
  local b = CreateFrame("Button", nil, Main); b:SetSize(NAVW - 24, 30); b:SetPoint("TOPLEFT", 12, y)
  local bg = round(b, "BACKGROUND"); bg:SetColorTexture(C.sel[1], C.sel[2], C.sel[3], 1); bg:Hide()
  b.bg = bg
  b.text = fs(b, F_SEMI, 13, C.muted); b.text:SetPoint("LEFT", 12, 0); b.text:SetText(text)
  b.key = key
  b:SetScript("OnClick", function() DB.page = key; refreshAll() end)
  b:SetScript("OnEnter", function(self) if DB.page ~= key then self.text:SetTextColor(1, 1, 1) end end)
  b:SetScript("OnLeave", function(self) if DB.page ~= key then self.text:SetTextColor(C.muted[1], C.muted[2], C.muted[3]) end end)
  navButtons[#navButtons + 1] = b
  return b
end
navButton("runs", "", -60); navButton("cons", "", -92); navButton("loot", "", -124)
local navSettings = navButton("settings", "", 0); navSettings:ClearAllPoints(); navSettings:SetPoint("BOTTOMLEFT", 12, 16)

local content = CreateFrame("Frame", nil, Main)
content:SetPoint("TOPLEFT", NAVW + 18, -14); content:SetPoint("BOTTOMRIGHT", -18, 18)
movable(Main, "main")
local mainClose = closeButton(Main, function() Main:Hide() end); mainClose:SetPoint("TOPRIGHT", -12, -12)

local who = fs(content, F_SEMI, 12, C.dim); who:SetPoint("TOPLEFT", 0, -4)

-- range: today / 7 days / all
local rangeButtons = {}
local rangeBox = CreateFrame("Frame", nil, content); rangeBox:SetSize(210, 26); rangeBox:SetPoint("TOPRIGHT", -26, 0)
do
  local bg = round(rangeBox, "BACKGROUND"); bg:SetColorTexture(C.card[1], C.card[2], C.card[3], 1)
  for i, k in ipairs({ "today", "week", "all" }) do
    local b = CreateFrame("Button", nil, rangeBox); b:SetSize(68, 22); b:SetPoint("LEFT", 2 + (i - 1) * 69, 0)
    local s = round(b, "ARTWORK", nil, 5); s:SetColorTexture(0.15, 0.16, 0.2, 1); b.sel = s
    b.text = fs(b, F_SEMI, 12); b.text:SetPoint("CENTER")
    b.key = k
    b:SetScript("OnClick", function() DB.range = k; refreshAll() end)
    rangeButtons[i] = b
  end
end

-- pages
local pages = {}
local function page(key)
  local p = CreateFrame("Frame", nil, content); p:SetPoint("TOPLEFT", 0, -36); p:SetPoint("BOTTOMRIGHT"); p:Hide()
  pages[key] = p
  return p
end

-- ---- runs page
local P = page("runs")
local tiles = {}
for i = 1, 6 do
  local t = card(P); t:SetSize(96, 54); t:SetPoint("TOPLEFT", (i - 1) * 105, 0)
  t:SetEdge({ C.card[1], C.card[2], C.card[3] })
  t.k = label(t, ""); t.k:SetPoint("TOPLEFT", 9, -8); t.k:SetWidth(80)
  t.v = fs(t, F_BOLD, 15); t.v:SetPoint("TOPLEFT", 9, -21); t.v:SetWidth(80)
  t.s = fs(t, F_SEMI, 10, C.dim); t.s:SetPoint("TOPLEFT", 9, -39); t.s:SetWidth(80)
  tiles[i] = t
end

local DETW = 210
local list = card(P); list:SetPoint("TOPLEFT", 0, -64); list:SetPoint("BOTTOMRIGHT", -(DETW + 10), 0)
local COLS = { { "#", 18 }, { "colStart", 36 }, { "colTime", 50 }, { "colGold", 42 }, { "colUsed", 38 }, { "colNet", 42 }, { "colDead", 26 }, { "colItem", 0 } }
local heads = {}
do
  local x = 10
  for i, c in ipairs(COLS) do
    local h = label(list, ""); h:SetPoint("TOPLEFT", x, -10); heads[i] = h
    x = x + c[2] + 4
  end
  local l = list:CreateTexture(nil, "ARTWORK"); l:SetColorTexture(0.12, 0.13, 0.17, 1); l:SetHeight(1)
  l:SetPoint("TOPLEFT", 1, -28); l:SetPoint("TOPRIGHT", -1, -28)
end
local ROWH, ROWS = 24, 13
local rows = {}
local listOffset, listData, selected = 0, {}, nil
local avgForColor = nil
local legend = fs(list, F_SEMI, 10, C.faint); legend:SetPoint("BOTTOMLEFT", 10, 8)
local emptyText = fs(list, F_SEMI, 12, C.muted); emptyText:SetPoint("CENTER"); emptyText:SetWidth(300); if emptyText.SetWordWrap then emptyText:SetWordWrap(true) end; emptyText:SetJustifyH("CENTER")

local showDetail -- set below
local function runTooltip(row, r)
  Tip:Begin(row, "RIGHT")
  Tip:Line(T("run"):format(r.n) .. "  ·  " .. date("%d/%m %H:%M", r.start), C.gold, nil, nil, F_BOLD, 11)
  if not r.tribute then Tip:Line(T("notTribute"), C.dim) end
  local diff = ""
  if avgForColor and r.tribute then local d = r.duration - avgForColor; diff = "  " .. T("vsAvg"):format((d < 0 and "-" or "+") .. dur(math.abs(d))) end
  Tip:Line(cap(T("colTime")), C.muted, dur(r.duration) .. diff, (avgForColor and r.duration <= avgForColor) and C.green or C.text)
  Tip:Line(cap(T("colGold")), C.muted, money((r.money or 0) + (r.lootValue or 0), true) .. ((r.cost or 0) > 0 and ("  -" .. money(r.cost, true) .. "  =  " .. money(r.net or 0, true)) or ""), C.text)
  Tip:Line(T("choRush"), C.muted, r.cho or T("unknown"))
  local d = r.deaths or 0
  Tip:Line(cap(T("colDead")), C.muted, d == 0 and T("deaths0") or (d == 1 and T("deaths1") or T("deathsN"):format(d)), d > 0 and C.red or C.green)
  local best = r.items and r.items[1]
  if best then Tip:Line((best.name or "?") .. (best.count > 1 and (" ×" .. best.count) or ""), { qualityColor(best.q) }, money(best.value, true)) end
  Tip:Line(T("clickMore"), C.faint, nil, nil, F_SEMI, 10)
  Tip:Done()
end

for i = 1, ROWS do
  local r = CreateFrame("Button", nil, list); r:SetHeight(ROWH)
  r:SetPoint("TOPLEFT", 1, -29 - (i - 1) * ROWH); r:SetPoint("TOPRIGHT", -1, -29 - (i - 1) * ROWH)
  local sel = round(r, "BACKGROUND", nil, 4); sel:SetColorTexture(C.sel[1], C.sel[2], C.sel[3], 1); sel:Hide(); r.sel = sel
  local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.04)
  local mark = r:CreateTexture(nil, "ARTWORK"); mark:SetPoint("TOPLEFT"); mark:SetPoint("BOTTOMLEFT"); mark:SetWidth(2); mark:SetColorTexture(1, 0.82, 0.29, 1); mark:Hide(); r.mark = mark
  local line = r:CreateTexture(nil, "BORDER"); line:SetColorTexture(0.12, 0.13, 0.17, 1); line:SetHeight(1); line:SetPoint("BOTTOMLEFT"); line:SetPoint("BOTTOMRIGHT")
  r.cells = {}
  local x = 9
  for c, col in ipairs(COLS) do
    local t = fs(r, F_SEMI, 12)
    t:SetPoint("LEFT", x, 0)
    if col[2] > 0 then t:SetWidth(col[2]) else t:SetPoint("RIGHT", -8, 0) end
    r.cells[c] = t
    x = x + col[2] + 4
  end
  r.cells[3]:SetFont(F_BOLD, 12, ""); r.cells[6]:SetFont(F_BOLD, 12, "")
  r:SetScript("OnClick", function(self) if self.run then selected = self.run; refreshAll() end end)
  r:SetScript("OnEnter", function(self) if self.run then runTooltip(self, self.run) end end)
  r:SetScript("OnLeave", hideTip)
  rows[i] = r
end
list:EnableMouseWheel(true)
list:SetScript("OnMouseWheel", function(_, d)
  listOffset = math.max(0, math.min(math.max(0, #listData - ROWS), listOffset - d * 3))
  refreshAll()
end)

-- detail card
local det = card(P, C.goldEdge); det:SetPoint("TOPRIGHT", 0, -64); det:SetPoint("BOTTOMRIGHT"); det:SetWidth(DETW)
local dHead = label(det, "", C.gold); dHead:SetPoint("TOPLEFT", 12, -12)
local dTime = fs(det, F_BOLD, 20); dTime:SetPoint("TOPLEFT", 12, -28)
local dCho = fs(det, F_SEMI, 11, C.muted); dCho:SetPoint("TOPLEFT", 12, -56); dCho:SetWidth(DETW - 24)
local dSplitH = label(det, ""); dSplitH:SetPoint("TOPLEFT", 12, -80)
local dSplits = {}
for i = 1, 3 do
  local k = fs(det, F_SEMI, 11, C.muted); k:SetPoint("TOPLEFT", 12, -96 - (i - 1) * 17); k:SetWidth(96)
  local v = fs(det, F_SEMI, 11); v:SetPoint("TOPRIGHT", -12, -96 - (i - 1) * 17); v:SetJustifyH("RIGHT")
  local b = bar4(det, 56); b:SetPoint("LEFT", k, "RIGHT", 4, 0)
  dSplits[i] = { k = k, v = v, b = b }
end
local dLootH = label(det, ""); dLootH:SetPoint("TOPLEFT", 12, -154)
local dLoot = {}
for i = 1, 4 do
  local b = CreateFrame("Button", nil, det); b:SetSize(DETW - 24, 16); b:SetPoint("TOPLEFT", 12, -170 - (i - 1) * 17)
  b.k = fs(b, F_SEMI, 11); b.k:SetPoint("LEFT"); b.k:SetWidth(DETW - 84)
  b.v = fs(b, F_BOLD, 11); b.v:SetPoint("RIGHT"); b.v:SetJustifyH("RIGHT")
  b:SetScript("OnEnter", function(self) if self.link then GameTooltip:SetOwner(self, "ANCHOR_LEFT"); pcall(GameTooltip.SetHyperlink, GameTooltip, self.link); GameTooltip:Show() end end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  dLoot[i] = b
end
local dUsedH = label(det, ""); dUsedH:SetPoint("TOPLEFT", 12, -248)
local dUsed = {}
for i = 1, 6 do
  local k = fs(det, F_SEMI, 11, C.muted); k:SetPoint("TOPLEFT", 12, -264 - (i - 1) * 16); k:SetWidth(DETW - 80)
  local v = fs(det, F_SEMI, 11); v:SetPoint("TOPRIGHT", -12, -264 - (i - 1) * 16); v:SetJustifyH("RIGHT")
  dUsed[i] = { k = k, v = v }
end
local dSep = det:CreateTexture(nil, "ARTWORK"); dSep:SetColorTexture(C.cardEdge[1], C.cardEdge[2], C.cardEdge[3], 1); dSep:SetHeight(1)
dSep:SetPoint("BOTTOMLEFT", 12, 36); dSep:SetPoint("BOTTOMRIGHT", -12, 36)
local dNetK = fs(det, F_SEMI, 13, C.muted); dNetK:SetPoint("BOTTOMLEFT", 12, 14)
local dNetV = fs(det, F_BOLD, 13, C.gold); dNetV:SetPoint("BOTTOMRIGHT", -12, 14); dNetV:SetJustifyH("RIGHT")

showDetail = function(r)
  local show = r ~= nil
  for _, o in ipairs({ dHead, dTime, dCho, dSplitH, dLootH, dUsedH, dNetK, dNetV, dSep }) do o:SetShown(show) end
  for _, s in ipairs(dSplits) do s.k:SetShown(show); s.v:SetShown(show); s.b:SetShown(show); s.b.fill:SetShown(show) end
  if not r then for _, b in ipairs(dLoot) do b:Hide() end for _, u in ipairs(dUsed) do u.k:Hide(); u.v:Hide() end return end
  dHead:SetText(T("run"):format(r.n) .. "  ·  " .. date("%H:%M", r.start))
  dTime:SetText(dur(r.duration))
  local d = r.deaths or 0
  local dt = d == 0 and T("deaths0") or (d == 1 and T("deaths1") or T("deathsN"):format(d))
  dCho:SetText(T("choRush") .. ": |cffe8eaf0" .. (r.cho or T("unknown")) .. "|r  ·  " .. (d > 0 and "|cffff8a7a" or "|cff5cd67c") .. dt .. "|r")
  dSplitH:SetText(T("splits"))
  local a = r.pull and (r.pull - r.start) or nil
  local b = (r.pull and r.kill) and (r.kill - r.pull) or nil
  local c = r.kill and (r["end"] - r.kill) or nil
  local mx = math.max(a or 0, b or 0, c or 0, 1)
  local S = { { T("sToGordok"), a }, { T("sFight"), b, d > 0 and C.red }, { T("sAfter"), c } }
  for i, s in ipairs(dSplits) do
    s.k:SetText(S[i][1]); s.v:SetText(dur(S[i][2])); s.b:Set((S[i][2] or 0) / mx, S[i][3])
  end
  dLootH:SetText(T("lootH"))
  local rowsL = {}
  for i = 1, math.min(3, #(r.items or {})) do rowsL[#rowsL + 1] = r.items[i] end
  rowsL[#rowsL + 1] = { name = T("goldMobs"), value = r.money or 0, plainRow = true }
  for i, bt in ipairs(dLoot) do
    local it = rowsL[i]
    if it then
      bt.k:SetText((it.name or "?") .. ((it.count or 1) > 1 and (" ×" .. it.count) or ""))
      if it.plainRow then bt.k:SetTextColor(C.muted[1], C.muted[2], C.muted[3]) else bt.k:SetTextColor(qualityColor(it.q)) end
      bt.v:SetText(money(it.value, true)); bt.link = it.link; bt:Show()
    else bt:Hide() end
  end
  dUsedH:SetText(T("usedH"))
  local used = {}
  for _, cdef in ipairs(CONS) do local n = r.used and r.used[cdef.key] if n and n > 0 then used[#used + 1] = { cdef, n } end end
  for i, u in ipairs(dUsed) do
    local e = used[i]
    if e then
      u.k:SetText((itemName(e[1].ids and e[1].ids[1]) or e[1].title or e[1].names[1]) .. "  ×" .. e[2])
      u.v:SetText(money(price(e[1].ids and e[1].ids[1]) * e[2], true)); u.k:Show(); u.v:Show()
    elseif i == 1 then u.k:SetText(T("nothing")); u.v:SetText(""); u.k:Show(); u.v:Show()
    else u.k:Hide(); u.v:Hide() end
  end
  dNetK:SetText(T("net"))
  dNetV:SetText(money(r.net or 0, true))
end

-- ---- consumables page
local PC = page("cons")
local consCard = card(PC); consCard:SetAllPoints()
local consHead = label(consCard, "", C.gold); consHead:SetPoint("TOPLEFT", 14, -14)
local consRows = {}
for i = 1, #CONS do
  local r = CreateFrame("Frame", nil, consCard); r:SetHeight(26); r:SetPoint("TOPLEFT", 14, -34 - (i - 1) * 28); r:SetPoint("RIGHT", -14, 0)
  r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(20, 20); r.icon:SetPoint("LEFT"); r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  r.k = fs(r, F_SEMI, 12); r.k:SetPoint("LEFT", 28, 0); r.k:SetWidth(220)
  r.n = fs(r, F_BOLD, 12); r.n:SetPoint("LEFT", 260, 0)
  r.per = fs(r, F_SEMI, 12, C.muted); r.per:SetPoint("LEFT", 330, 0)
  r.cost = fs(r, F_BOLD, 12); r.cost:SetPoint("RIGHT"); r.cost:SetJustifyH("RIGHT")
  consRows[i] = r
end
local consTotal = fs(consCard, F_BOLD, 13, C.gold); consTotal:SetPoint("BOTTOMRIGHT", -14, 14); consTotal:SetJustifyH("RIGHT")

-- ---- loot page
local PL = page("loot")
local lootCard = card(PL); lootCard:SetAllPoints()
local lootHead = label(lootCard, "", C.gold); lootHead:SetPoint("TOPLEFT", 14, -14)
local lootRows = {}
for i = 1, 14 do
  local r = CreateFrame("Button", nil, lootCard); r:SetHeight(24); r:SetPoint("TOPLEFT", 14, -34 - (i - 1) * 26); r:SetPoint("RIGHT", -14, 0)
  r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(20, 20); r.icon:SetPoint("LEFT"); r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  r.k = fs(r, F_SEMI, 12); r.k:SetPoint("LEFT", 28, 0); r.k:SetWidth(300)
  r.n = fs(r, F_SEMI, 12, C.muted); r.n:SetPoint("LEFT", 340, 0)
  r.v = fs(r, F_BOLD, 12); r.v:SetPoint("RIGHT"); r.v:SetJustifyH("RIGHT")
  r:SetScript("OnEnter", function(self) if self.link then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); pcall(GameTooltip.SetHyperlink, GameTooltip, self.link); GameTooltip:Show() end end)
  r:SetScript("OnLeave", function() GameTooltip:Hide() end)
  lootRows[i] = r
end

-- ---- settings page
local setSecure
local function slotHidden(c) return DB and DB.hide and DB.hide[c.key] end
local PS = page("settings")
local setCard = card(PS); setCard:SetAllPoints()
local toggles = {}
local function toggle(i, key, onChange)
  local r = CreateFrame("Button", nil, setCard); r:SetHeight(24); r:SetPoint("TOPLEFT", 16, -10 - (i - 1) * 26); r:SetPoint("RIGHT", -16, 0)
  r.text = fs(r, F_SEMI, 13); r.text:SetPoint("LEFT")
  local off = r:CreateTexture(nil, "ARTWORK"); off:SetSize(32, 18); off:SetPoint("RIGHT"); off:SetTexture(TEX .. "ToggleOff"); off:SetTexCoord(0, 1, 0, 36 / 64)
  local on = r:CreateTexture(nil, "ARTWORK"); on:SetAllPoints(off); on:SetTexture(TEX .. "ToggleOn"); on:SetTexCoord(0, 1, 0, 36 / 64)
  r.on, r.off, r.key = on, off, key
  r:SetScript("OnClick", function() DB[key] = not DB[key]; if onChange then onChange() end refreshAll() end)
  toggles[#toggles + 1] = r
end
local function pill(parent, w)
  local b = CreateFrame("Button", nil, parent); b:SetSize(w, 26)
  local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetTexture(TEX .. "Pill"); bg:SetTexCoord(0, 240 / 256, 0, 48 / 64)
  b.text = fs(b, F_SEMI, 12); b.text:SetPoint("CENTER")
  b:SetScript("OnEnter", function() b.text:SetTextColor(1, 0.82, 0.4) end)
  b:SetScript("OnLeave", function() b.text:SetTextColor(C.text[1], C.text[2], C.text[3]) end)
  return b
end
local function stepper(x, key, apply)
  local head = label(setCard, ""); head:SetPoint("TOPLEFT", x, -282)
  local minus = pill(setCard, 26); minus:SetPoint("TOPLEFT", x, -298); minus.text:SetText("-")
  local val = fs(setCard, F_BOLD, 12); val:SetPoint("LEFT", minus, "RIGHT", 6, 0); val:SetWidth(44); val:SetJustifyH("CENTER")
  local plus = pill(setCard, 26); plus:SetPoint("LEFT", val, "RIGHT", 6, 0); plus.text:SetText("+")
  local function set(d)
    local v = math.floor(((DB[key] or 1) + d) * 20 + 0.5) / 20
    DB[key] = math.max(0.5, math.min(1.5, v))
    apply(); refreshAll()
  end
  minus:SetScript("OnClick", function() set(-0.05) end)
  plus:SetScript("OnClick", function() set(0.05) end)
  return function(text) head:SetText(text); val:SetText(math.floor((DB[key] or 1) * 100 + 0.5) .. "%") end
end
local barStep = stepper(16, "barScale", function() setSecure() end)
local checkStep = stepper(220, "checkScale", function() applyScale(CheckList, "check", DB.checkScale) end)
local slotHead = label(setCard, ""); slotHead:SetPoint("TOPLEFT", 16, -334)
local slotBtns = {}
for i, c in ipairs(CONS) do
  local b = CreateFrame("Button", nil, setCard); b:SetSize(28, 28); b:SetPoint("TOPLEFT", 16 + (i - 1) * 34, -350)
  b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetPoint("TOPLEFT", 1, -1); b.icon:SetPoint("BOTTOMRIGHT", -1, 1); b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  edges(b, { 0.18, 0.2, 0.24 }, "OVERLAY", 1)
  local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(b.icon); hl:SetColorTexture(1, 1, 1, 0.12)
  b.cons = c
  b:SetScript("OnClick", function()
    DB.hide = DB.hide or {}
    DB.hide[c.key] = not DB.hide[c.key] or nil
    setSecure(); refreshAll()
    if b:IsMouseOver() then b:GetScript("OnEnter")(b) end
  end)
  b:SetScript("OnEnter", function()
    Tip:Begin(b, "BOTTOM")
    local id = BAG.item[c.key] or (c.ids and c.ids[1])
    Tip:Line(c.kind == "pet" and "Pet" or (itemName(id) or c.title or c.names[1]), C.text, nil, nil, F_BOLD, 13)
    if slotHidden(c) then Tip:Line(T("slotOff"), C.red) else Tip:Line(T("slotOn"), C.green) end
    Tip:Line(T("slotClick"), C.faint, nil, nil, F_SEMI, 10)
    Tip:Done()
  end)
  b:SetScript("OnLeave", hideTip)
  slotBtns[i] = b
end
local langBtn = pill(setCard, 150); langBtn:SetPoint("BOTTOMLEFT", 16, 16)
langBtn:SetScript("OnClick", function() DB.lang = DB.lang == "da" and "en" or "da"; refreshAll() end)
-- the slash commands as buttons
local function actionBtn(w, key, tipKey, cmd)
  local b = pill(setCard, w)
  b.key = key
  b:SetScript("OnClick", function() SlashCmdList.TRIBUTEETA(cmd) end)
  b:HookScript("OnEnter", function() Tip:Begin(b, "TOP"); Tip:Line(T(key), C.text, nil, nil, F_BOLD, 12); Tip:Line(T(tipKey), C.muted); Tip:Line("/tribute " .. cmd, C.faint, nil, nil, F_SEMI, 10); Tip:Done() end)
  b:HookScript("OnLeave", hideTip)
  return b
end
local checkBtn = actionBtn(150, "btnCheck", "btnCheckTip", "check"); checkBtn:SetPoint("LEFT", langBtn, "RIGHT", 8, 0)
local resetBtn = actionBtn(200, "btnReset", "btnResetTip", "reset"); resetBtn:SetPoint("LEFT", checkBtn, "RIGHT", 8, 0)
local helpText = fs(setCard, F_SEMI, 11, C.faint); helpText:SetPoint("BOTTOMLEFT", 16, 52); helpText:SetWidth(540); if helpText.SetWordWrap then helpText:SetWordWrap(true) end

-- ---------------------------------------------------------------- consumable bar
local Bar = CreateFrame("Frame", "TributeETABar", UIParent)
Bar:SetSize(100, 42); Bar:SetFrameStrata("MEDIUM")
skin(Bar)
local barLogo = fs(Bar, F_BOLD, 10); barLogo:SetPoint("TOPLEFT", 10, -12); barLogo:SetText(""); barLogo:Hide()
local barLine = Bar:CreateTexture(nil, "ARTWORK"); barLine:SetSize(12, 2); barLine:SetPoint("TOPLEFT", barLogo, "BOTTOMLEFT", 0, -3); barLine:Hide()
local slots = {}
local pending -- secure attribute changes wait for the end of combat
local function slotTooltip(b)
  local c = b.cons
  Tip:Begin(b, "BOTTOM")
  local id = BAG.item[c.key] or (c.ids and c.ids[1])
  local name = c.kind == "pet" and (UnitName("pet") or "Pet") or (itemName(id) or c.title or c.names[1])
  local _, q = itemInfo(id or 0)
  Tip:Line(name, { qualityColor(q) }, nil, nil, F_BOLD, 13)
  local st, txt, left = b.state, b.txt, b.left
  local col = st == "ok" and C.green or st == "low" and C.gold or C.red
  local status
  if c.kind == "pet" then status = txt
  elseif c.kind == "count" then status = (BAG.count[c.key] or 0) == 0 and T("noneBags") or T("inBags"):format(BAG.count[c.key])
  elseif st == "miss" then status = T("needUse")
  elseif left and left < 300 then status = T("runsOut"):format(dur(left))
  else status = T("active"):format(txt) end
  Tip:Line(status, col)
  if c.kind ~= "pet" and c.kind ~= "count" and (BAG.count[c.key] or 0) > 0 then Tip:Line(T("inBags"):format(BAG.count[c.key]), C.muted) end
  if c.kind ~= "pet" then
    local S = stats()
    if S.runs > 0 then Tip:Line(T("perRunUse"), C.muted, string.format("%.1f", (S.used[c.key] or 0) / S.runs)) end
    local p = price(id)
    if p > 0 then Tip:Line(T("ahPrice"), C.muted, money(p)) end
  end
  if c.kind ~= "count" and c.kind ~= "pet" and st == "ok" then Tip:Line(T("barTipActive"), C.gold, nil, nil, F_SEMI, 10) end
  Tip:Line(T("barTipUse"), C.faint, nil, nil, F_SEMI, 10)
  Tip:Done()
end
for i, c in ipairs(CONS) do
  local b = CreateFrame("Button", "TributeETASlot" .. i, Bar, "SecureActionButtonTemplate")
  b:SetSize(26, 26); b:RegisterForClicks("AnyUp", "AnyDown")
  b:SetAttribute("type2", "macro"); b:SetAttribute("macrotext2", "/tribute settings")
  b.cons = c
  local icon = b:CreateTexture(nil, "ARTWORK"); icon:SetPoint("TOPLEFT", 1, -1); icon:SetPoint("BOTTOMRIGHT", -1, 1); icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  b.icon = icon
  edges(b, { 0.18, 0.2, 0.24 }, "OVERLAY", 1)
  local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(icon); hl:SetColorTexture(1, 1, 1, 0.12)
  b.count = fs(b, F_BOLD, 10); b.count:SetPoint("BOTTOMRIGHT", 0, 1)
  -- a dark outline and shadow, so the number reads on bright icons too
  b.count:SetFont(F_BOLD, 10, "OUTLINE"); b.count:SetShadowColor(0, 0, 0, 1); b.count:SetShadowOffset(1, -1); b.count:SetJustifyH("RIGHT")
  b.state_ = b:CreateTexture(nil, "OVERLAY"); b.state_:SetHeight(2); b.state_:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 2, -2); b.state_:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", -2, -2)
  b:SetPoint("TOPLEFT", 46 + (i - 1) * 30, -7)
  b:SetScript("OnEnter", slotTooltip)
  b:SetScript("OnLeave", hideTip)
  slots[i] = b
end
Bar:SetWidth(46 + #CONS * 30 + 6)
Bar:Hide()
movable(Bar, "bar", true)

-- A buff that is already on (food, elixir, oil, stout) needs a double-click, so a stray click
-- doesn't waste one. The first click arms the slot for a moment; the second one uses it.
-- Potions and other counted items use on one click. Secure attributes: out of combat only.
local ARM = 0.6
local function blocked(b)
  local c = b.cons
  if c.kind == "count" or c.kind == "pet" or b.state ~= "ok" then return false end
  return not (b.armed and GetTime() - b.armed < ARM)
end
local function applyType(b)
  if combat() then return end
  local c = b.cons
  local id = BAG.item[c.key]
  if c.kind ~= "pet" and id and not blocked(b) then b:SetAttribute("type1", "item") else b:SetAttribute("type1", nil) end
end
for _, b in ipairs(slots) do
  b:SetScript("PostClick", function(self, button, down)
    if button ~= "LeftButton" or down or combat() then return end
    if blocked(self) then
      self.armed = GetTime()
      applyType(self)
      if Tip:IsShown() and Tip.owner == self then Tip:Line(T("armed"), C.gold, nil, nil, F_BOLD, 11); Tip:Done() end
      C_Timer.After(ARM + 0.05, function() self.armed = nil; applyType(self) end)
    else
      self.armed = nil
    end
  end)
end
setSecure = function()
  if combat() then pending = true return end
  pending = nil
  local n = 0
  local down = DB and DB.barVertical
  for _, b in ipairs(slots) do
    b:ClearAllPoints()
    if slotHidden(b.cons) then b:Hide()
    else
      if down then b:SetPoint("TOPLEFT", Bar, "TOPLEFT", 8, -8 - n * 30)
      else b:SetPoint("TOPLEFT", Bar, "TOPLEFT", 8 + n * 30, -8) end
      b:Show()
      n = n + 1
    end
  end
  n = math.max(1, n)
  -- 8 around the icons, 4 between them (and room under each for its status line)
  if down then Bar:SetSize(42, n * 30 + 12) else Bar:SetSize(n * 30 + 12, 42) end
  if DB then applyScale(Bar, "bar", DB.barScale) end
  for _, b in ipairs(slots) do
    local c = b.cons
    local id = BAG.item[c.key]
    if c.kind ~= "pet" and id then
      b:SetAttribute("item1", "item:" .. id)
      if c.kind == "weapon" then b:SetAttribute("target-slot1", 16) else b:SetAttribute("target-slot1", nil) end
    else
      b:SetAttribute("item1", nil)
    end
    applyType(b)
  end
end

-- ---------------------------------------------------------------- the Seaforium button
-- Its own big button for the door charges: put it where you want (shift-drag) and make it the
-- size you want (drag the corner). Secure, so moving and sizing only work out of combat.
local Sea = CreateFrame("Button", "TributeETASeaforium", UIParent, "SecureActionButtonTemplate")
Sea:SetSize(44, 44); Sea:SetFrameStrata("MEDIUM"); Sea:Hide()
Sea:RegisterForClicks("AnyUp", "AnyDown")
Sea:SetAttribute("type1", "item")
Sea:SetAttribute("shift-type1", "macro"); Sea:SetAttribute("shift-macrotext1", "")   -- shift-click: nothing, so shift-drag can move it
Sea:SetAttribute("type2", "macro"); Sea:SetAttribute("macrotext2", "/tribute settings")
Sea.icon = Sea:CreateTexture(nil, "ARTWORK"); Sea.icon:SetPoint("TOPLEFT", 1, -1); Sea.icon:SetPoint("BOTTOMRIGHT", -1, 1); Sea.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
edges(Sea, { 0.18, 0.2, 0.24 }, "OVERLAY", 1)
local seaHl = Sea:CreateTexture(nil, "HIGHLIGHT"); seaHl:SetAllPoints(Sea.icon); seaHl:SetColorTexture(1, 1, 1, 0.12)
Sea.cd = CreateFrame("Cooldown", nil, Sea, "CooldownFrameTemplate"); Sea.cd:SetAllPoints(Sea.icon)
Sea.count = Sea:CreateFontString(nil, "OVERLAY"); Sea.count:SetPoint("BOTTOMRIGHT", -2, 2)
Sea.count:SetShadowColor(0, 0, 0, 1); Sea.count:SetShadowOffset(1, -1)
Sea:SetMovable(true); Sea:SetResizable(true); Sea:SetClampedToScreen(true); Sea:RegisterForDrag("LeftButton")
if Sea.SetResizeBounds then Sea:SetResizeBounds(24, 24, 160, 160) elseif Sea.SetMinResize then Sea:SetMinResize(24, 24); Sea:SetMaxResize(160, 160) end
local function seaSave()
  local l, t = Sea:GetLeft(), Sea:GetTop()
  if l and t then DB.pos.sea = { l, t }; Sea:ClearAllPoints(); Sea:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t) end
end
local function seaFont()
  local sz = math.floor(Sea:GetWidth() + 0.5)
  Sea.count:SetFont(F_BOLD, math.max(9, math.floor(sz * 0.28)), "OUTLINE")
end
Sea:SetScript("OnDragStart", function(self) if IsShiftKeyDown() and not DB.locked and not combat() then self:StartMoving() end end)
Sea:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); seaSave() end)
-- the grip in the corner
local grip = CreateFrame("Button", nil, Sea)
grip:SetSize(12, 12); grip:SetPoint("BOTTOMRIGHT", 2, -2); grip:SetAlpha(0)
grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
grip:SetScript("OnMouseDown", function() if not DB.locked and not combat() then Sea:StartSizing("BOTTOMRIGHT") end end)
grip:SetScript("OnMouseUp", function()
  Sea:StopMovingOrSizing()
  if combat() then return end
  local sz = math.floor(math.max(Sea:GetWidth(), Sea:GetHeight()) + 0.5)
  sz = math.max(24, math.min(160, sz))
  Sea:SetSize(sz, sz); DB.seaSize = sz
  seaSave(); seaFont()
end)
Sea:SetScript("OnSizeChanged", function() seaFont() end)
local function seaTip(self)
  if not DB.locked then grip:SetAlpha(1) end
  Tip:Begin(self, "BOTTOM")
  local id = BAG.item.seaforium or 4398
  Tip:Line(itemName(id) or "Large Seaforium Charge", C.text, nil, nil, F_BOLD, 13)
  local n = BAG.count.seaforium or 0
  Tip:Line(n > 0 and T("inBags"):format(n) or T("noneBags"), n > 0 and C.green or C.red)
  Tip:Line(T("seaTip"), C.faint, nil, nil, F_SEMI, 10)
  Tip:Done()
end
Sea:SetScript("OnEnter", seaTip)
grip:SetScript("OnEnter", function() grip:SetAlpha(1) end)
Sea:SetScript("OnLeave", function() if not grip:IsMouseOver() then grip:SetAlpha(0) end hideTip() end)
grip:SetScript("OnLeave", function() if not Sea:IsMouseOver() then grip:SetAlpha(0) end end)

local function updateSea()
  local want = DB.seaBtn and (DB.barAlways or nearDM())
  if not combat() then
    Sea:SetShown(want and true or false)
    local id = BAG.item.seaforium or 4398
    Sea:SetAttribute("item1", "item:" .. id)
  end
  if not want then return end
  local id = BAG.item.seaforium or 4398
  local n = BAG.count.seaforium or 0
  Sea.icon:SetTexture(itemIcon(id) or 134400)
  Sea.icon:SetDesaturated(n == 0)
  Sea.count:SetText(n > 0 and n or "")
  Sea:SetEdge(n == 0 and { 0.48, 0.23, 0.2 } or { 0.18, 0.2, 0.24 })
  local ok, start, dur2 = pcall(function()
    if C_Container and C_Container.GetItemCooldown then return C_Container.GetItemCooldown(id) end
    return GetItemCooldown(id)
  end)
  start, dur2 = plain(start), plain(dur2)
  if ok and type(start) == "number" and type(dur2) == "number" and dur2 > 1.5 then Sea.cd:SetCooldown(start, dur2) else Sea.cd:Clear() end
end

local function updateBar()
  updateSea()
  local want = DB.bar and (DB.barAlways or nearDM())
  if not combat() then Bar:SetShown(want and true or false) end
  if not want then return end
  local list = auras()
  for _, b in ipairs(slots) do
    local c = b.cons
    local st, txt, left = slotState(c, list)
    local was = b.state
    b.state, b.txt, b.left = st, txt, left
    if was ~= st then applyType(b) end
    local id = BAG.item[c.key] or (c.ids and c.ids[1])
    local tex = c.kind == "pet" and (UnitExists("pet") and (GetPetIcon and GetPetIcon()) or 132161) or itemIcon(id) or 134400
    b.icon:SetTexture(tex)
    b.icon:SetDesaturated(st == "miss" and (BAG.count[c.key] or 0) == 0 and c.kind ~= "pet")
    local col = st == "ok" and { 0.18, 0.2, 0.24 } or st == "low" and { 0.43, 0.35, 0.13 } or { 0.48, 0.23, 0.2 }
    b:SetEdge(col)
    local n = BAG.count[c.key]
    b.count:SetText((c.kind ~= "pet" and n and n > 0) and n or "")
    -- a thin line under the icon: red = missing, gold = runs out soon, nothing = fine
    local tc = st == "low" and C.gold or C.red
    b.state_:SetColorTexture(tc[1], tc[2], tc[3], 0.9)
    b.state_:SetShown(st ~= "ok")
  end
end

-- ---------------------------------------------------------------- small window
local Small = CreateFrame("Button", "TributeETASmall", UIParent)
Small:SetSize(240, 112); Small:SetFrameStrata("MEDIUM"); Small:Hide()
skin(Small)
movable(Small, "small")
local smLogo = logo(Small, 13); smLogo:SetPoint("TOPLEFT", 14, -14)
local smRun = label(Small, "", C.gold); smRun:SetPoint("LEFT", smLogo, "RIGHT", 10, 0)
local smToday = fs(Small, F_SEMI, 10, C.dim); smToday:SetPoint("TOPRIGHT", -14, -15); smToday:SetJustifyH("RIGHT")
local smRows = {}
for i = 1, 4 do
  local k = fs(Small, F_SEMI, 12, C.muted); k:SetPoint("TOPLEFT", 14, -36 - (i - 1) * 17)
  local v = fs(Small, F_SEMI, 12); v:SetPoint("TOPRIGHT", -14, -36 - (i - 1) * 17); v:SetJustifyH("RIGHT")
  smRows[i] = { k = k, v = v }
end
Small:RegisterForClicks("AnyUp")
Small:SetScript("OnClick", function(_, btn) if btn == "RightButton" then DB.page = "settings"; Main:Show() else Main:SetShown(not Main:IsShown()) end end)

local function updateSmall(S)
  local want = DB.small and (inDM() or RUN ~= nil)
  Small:SetShown(want and true or false)
  if not want then return end
  if RUN then
    smRun:SetText(T("run"):format(RUN.n) .. "  ·  " .. dur(now() - RUN.start))
    smRows[1].v:SetText(money((RUN.money or 0) + (RUN.lootValue or 0), true))
  else smRun:SetText(""); smRows[1].v:SetText("-") end
  smToday:SetText(T("todayN"):format(S.runs))
  smRows[1].k:SetText(T("thisRun"))
  local last
  for _, r in ipairs(DB.runs) do if r.tribute then last = r break end end
  smRows[2].k:SetText(T("lastRun")); smRows[2].v:SetText(last and (dur(last.duration) .. "  ·  " .. money(last.net or 0, true)) or "-")
  smRows[3].k:SetText(T("average")); smRows[3].v:SetText(S.avg and (dur(S.avg) .. "  ·  " .. money(S.net / math.max(1, S.runs), true)) or "-")
  smRows[4].k:SetText(T("netHour")); smRows[4].v:SetText(S.runs > 0 and money(S.perHour, true) or "-")
  smRows[4].v:SetTextColor(C.gold[1], C.gold[2], C.gold[3])
end

-- ---------------------------------------------------------------- checklist
CheckList = CreateFrame("Frame", "TributeETACheck", UIParent)
CheckList:SetSize(260, 200); CheckList:SetFrameStrata("HIGH"); CheckList:Hide()
skin(CheckList)
movable(CheckList, "check")
local ckHead = label(CheckList, "", C.gold); ckHead:SetPoint("TOPLEFT", 12, -13)
local ckClose = closeButton(CheckList, function() CheckList:Hide() end); ckClose:SetPoint("TOPRIGHT", -6, -7)
local ckRows = {}
for i = 1, 9 do
  local mark = CheckList:CreateTexture(nil, "ARTWORK"); mark:SetSize(11, 11); mark:SetPoint("TOPLEFT", 12, -34 - (i - 1) * 16)
  local k = fs(CheckList, F_SEMI, 10); k:SetPoint("LEFT", mark, "RIGHT", 5, 0); k:SetWidth(150); k:SetJustifyH("LEFT")
  if k.SetWordWrap then k:SetWordWrap(false) end
  local v = fs(CheckList, F_SEMI, 10); v:SetPoint("TOPRIGHT", -12, -33 - (i - 1) * 16); v:SetJustifyH("RIGHT")
  ckRows[i] = { mark = mark, k = k, v = v }
end
function CheckList:Open()
  DB.checkShown = now()
  scanBags()
  local items = {}
  local miss = 0
  local function add(ok, text, val, neutral)
    if not ok and not neutral then miss = miss + 1 end
    items[#items + 1] = { ok = ok, text = text, val = val, neutral = neutral }
  end
  for _, key in ipairs({ "seaforium", "invis", "manapot", "grenade" }) do
    local c = CONS_BY_KEY[key]; local n = BAG.count[key] or 0
    add(n >= (c.need or 1), itemName(BAG.item[key] or c.ids[1]) or c.names[1], n > 0 and tostring(n) or T("missing"))
  end
  local list = auras()
  for _, key in ipairs({ "food", "mageblood", "oil" }) do
    local c = CONS_BY_KEY[key]; local st, txt = slotState(c, list)
    local have = (BAG.count[key] or 0) > 0
    add(st ~= "miss" or have, itemName(BAG.item[key] or (c.ids and c.ids[1])) or c.title or c.names[1], st ~= "miss" and txt or (have and T("inBags"):format(BAG.count[key]) or T("missing")))
  end
  add(BAG.free >= 6, T("bagSpace"), tostring(BAG.free))
  local petOk = UnitExists("pet") and not UnitIsDead("pet")
  if select(2, UnitClass("player")) == "HUNTER" then add(petOk, petOk and T("petOk") or T("petMissing"), "") end
  ckHead:SetText(miss > 0 and T("readyMissing"):format(miss) or T("ready"))
  for i, r in ipairs(ckRows) do
    local it = items[i]
    if it then
      r.mark:SetTexture(it.ok and "Interface\\RaidFrame\\ReadyCheck-Ready" or "Interface\\RaidFrame\\ReadyCheck-NotReady")
      local c = it.ok and C.green or C.red
      r.v:SetTextColor(c[1], c[2], c[3])
      r.k:SetText(it.text); r.v:SetText(it.val)
      r.mark:Show(); r.k:Show(); r.v:Show()
    else r.mark:Hide(); r.k:Hide(); r.v:Hide() end
  end
  self:SetHeight(42 + math.min(#items, 9) * 16)
  self:SetScale(DB.checkScale or 1)
  place(self, "check", "TOP", UIParent, "TOP", 0, -160)
  self:Show()
  C_Timer.After(30, function() if self:IsShown() and not self:IsMouseOver() then self:Hide() end end)
end

-- ---------------------------------------------------------------- reminders (Kromcrush, Cho'Rush, Kreeg)
Alert = CreateFrame("Frame", "TributeETAAlert", UIParent)
Alert:SetSize(360, 96); Alert:SetFrameStrata("HIGH"); Alert:Hide()
skin(Alert)
movable(Alert, "alert")
local alBg = Alert:CreateTexture(nil, "BORDER"); alBg:SetPoint("TOPLEFT", 6, -6); alBg:SetPoint("BOTTOMRIGHT", -6, 6); alBg:SetColorTexture(0.42, 0.33, 0.12, 0.18)
local alHead = label(Alert, "", C.gold); alHead:SetPoint("TOPLEFT", 18, -16)
local alText = fs(Alert, F_BOLD, 14); alText:SetPoint("TOPLEFT", 18, -32); alText:SetWidth(324); if alText.SetWordWrap then alText:SetWordWrap(true) end
local alSub = fs(Alert, F_SEMI, 12, C.muted); alSub:SetPoint("TOPLEFT", alText, "BOTTOMLEFT", 0, -6); alSub:SetWidth(324); if alSub.SetWordWrap then alSub:SetWordWrap(true) end
local alClose = closeButton(Alert, function() Alert:Hide() end); alClose:SetPoint("TOPRIGHT", -8, -8)
local function sizeAlert() Alert:SetHeight(44 + alText:GetStringHeight() + alSub:GetStringHeight() + 16) end
function Alert:ShowCho(kind)
  if self.krom then return end
  alHead:SetText(T("choRush"):upper() .. "  ·  " .. kind:upper())
  alText:SetText(kind == "Mage" and T("choMage") or kind == "Shaman" and T("choShaman") or T("choPriest"))
  alSub:SetText("")
  sizeAlert(); place(self, "alert", "TOP", UIParent, "TOP", 0, -120); self:Show()
  C_Timer.After(14, function() if not self.krom then self:Hide() end end)
end
function Alert:ShowKrom()
  self.krom = true
  scanBags()
  alHead:SetText(T("kromTitle"))
  alText:SetText(T("kromText"))
  local stout = BAG.count.stout or 0
  alSub:SetText(T("kromSub") .. (stout < 3 and ("\n" .. T("kreeg"):format(stout)) or ""))
  sizeAlert(); place(self, "alert", "TOP", UIParent, "TOP", 0, -120); self:Show()
  C_Timer.After(240, function() if self.krom then self.krom = nil; self:Hide() end end)
end

-- ---------------------------------------------------------------- minimap button
local mmb = CreateFrame("Button", "TributeETAMinimapButton", Minimap)
mmb:Hide(); mmb:SetSize(31, 31); mmb:SetFrameStrata("MEDIUM"); mmb:SetFrameLevel(8); mmb:RegisterForClicks("AnyUp"); mmb:RegisterForDrag("LeftButton")
mmb:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
do
  local bg = mmb:CreateTexture(nil, "BACKGROUND"); bg:SetSize(20, 20); bg:SetPoint("TOPLEFT", 7, -5); bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  local icon = mmb:CreateTexture(nil, "ARTWORK"); icon:SetSize(21, 21); icon:SetPoint("TOPLEFT", 5, -5); icon:SetTexture(TEX .. "Logo")
  local border = mmb:CreateTexture(nil, "OVERLAY"); border:SetSize(53, 53); border:SetPoint("TOPLEFT"); border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  -- look like a LibDBIcon button: centred like the others in minimap bags, and skins such as
  -- DarkMode (which dress every "LibDBIcon10_" button, ring included) dress this one too
  bg:ClearAllPoints(); icon:ClearAllPoints(); border:ClearAllPoints(); border:SetPoint("TOPLEFT")
  if AddonCompartmentFrame then
    border:SetSize(50, 50); bg:SetSize(24, 24); bg:SetPoint("CENTER"); icon:SetSize(18, 18); icon:SetPoint("CENTER")
  else
    border:SetSize(53, 53); bg:SetSize(20, 20); bg:SetPoint("TOPLEFT", 7, -5); icon:SetSize(17, 17); icon:SetPoint("TOPLEFT", 7, -6)
  end
  if _G["LibDBIcon10_TributeETA"] == nil then _G["LibDBIcon10_TributeETA"] = mmb end
end
local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
local function placeMM()
  local a = math.rad(DB.mmAngle or 200)
  mmb:ClearAllPoints(); mmb:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * 80, math.sin(a) * 80)
end
mmb:SetScript("OnDragStart", function(self)
  self:SetScript("OnUpdate", function()
    local mx, my = Minimap:GetCenter(); local px, py = GetCursorPosition(); local s = Minimap:GetEffectiveScale()
    DB.mmAngle = math.deg(atan2(py / s - my, px / s - mx)); placeMM()
  end)
end)
mmb:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
mmb:SetScript("OnClick", function(_, btn)
  if btn == "RightButton" then DB.page = "settings"; Main:Show(); refreshAll() else Main:SetShown(not Main:IsShown()) end
end)
mmb:SetScript("OnEnter", function(self)
  local S = stats()
  Tip:Begin(self, "BOTTOM")
  Tip:Line("Tribute|cffffd24aETA|r", C.text, nil, nil, F_BOLD, 13)
  Tip:Line(T("tRuns"), C.muted, tostring(S.runs))
  Tip:Line(T("tAvg"), C.muted, S.avg and dur(S.avg) or "-")
  Tip:Line(T("tPerHour"), C.muted, money(S.perHour, true), C.gold)
  Tip:Line((T("mmTip"):gsub("\n", "  ·  ")), C.faint, nil, nil, F_SEMI, 10)
  Tip:Done()
end)
mmb:SetScript("OnLeave", hideTip)

-- ---------------------------------------------------------------- refresh
refreshAll = function()
  if not DB then return end
  local S = stats()
  -- nav + texts
  navLogo:SetText("Tribute|cffffd24aETA|r")
  local names = { runs = T("runs"), cons = T("cons"), loot = T("loot"), settings = T("settings") }
  for _, b in ipairs(navButtons) do
    b.text:SetText(names[b.key])
    local on = DB.page == b.key
    b.bg:SetShown(on)
    local c = on and C.gold or C.muted
    b.text:SetTextColor(c[1], c[2], c[3])
  end
  local _, cls = UnitClass("player")
  local cc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
  who:SetText((cc and ("|c" .. (cc.colorStr or "ffaad372")) or "|cffaad372") .. (UnitName("player") or "") .. "|r  ·  Dire Maul North" .. (RUN and ("  ·  |cffffd24a" .. T("run"):format(RUN.n) .. " " .. dur(now() - RUN.start) .. "|r") or ""))
  local rn = { T("today"), T("week"), T("all") }
  for i, b in ipairs(rangeButtons) do
    b.text:SetText(rn[i]); local on = DB.range == b.key; b.sel:SetShown(on)
    local c = on and C.text or C.dim; b.text:SetTextColor(c[1], c[2], c[3])
  end
  rangeBox:SetShown(DB.page ~= "settings")
  for k, p in pairs(pages) do p:SetShown(DB.page == k) end

  if Main:IsShown() and DB.page == "runs" then
    local tv = {
      { T("tRuns"), tostring(S.runs), ((S.all or 0) > S.runs) and T("noTribN"):format(S.all - S.runs) or T("total"):format(longDur(S.time)), C.text },
      { T("tAvg"), S.avg and dur(S.avg) or "-", S.best and T("best"):format(dur(S.best)) or "", C.text },
      { T("tGold"), money(S.gold, true), T("beforeCost"), C.text },
      { T("tNet"), (S.net >= 0 and "+" or "") .. money(S.net, true), S.runs > 0 and T("perRun"):format(money(S.net / S.runs, true)) or "", C.green },
      { T("tPerHour"), money(S.perHour, true), S.bestHour > 0 and T("bestHour"):format(money(S.bestHour, true)) or "", C.gold },
      { T("tDeaths"), tostring(S.allDeaths or 0), T("inRuns"):format(S.allDeathRuns or 0, S.all or 0), (S.allDeaths or 0) > 0 and C.red or C.text },
    }
    for i, t in ipairs(tiles) do
      t.k:SetText(tv[i][1]); t.v:SetText(tv[i][2]); t.s:SetText(tv[i][3]); t.v:SetTextColor(tv[i][4][1], tv[i][4][2], tv[i][4][3])
    end
    for i, h in ipairs(heads) do local k = COLS[i][1]; h:SetText(k == "#" and "#" or T(k)) end
    listData = S.list
    avgForColor = S.avg
    listOffset = math.max(0, math.min(listOffset, math.max(0, #listData - ROWS)))
    if selected then local found for _, r in ipairs(listData) do if r == selected then found = true end end if not found then selected = nil end end
    if not selected then for _, r in ipairs(listData) do if r.tribute then selected = r break end end end
    for i, row in ipairs(rows) do
      local r = listData[i + listOffset]
      row.run = r
      if r then
        local today = date("%Y%m%d", r.start) == date("%Y%m%d")
        local cells = row.cells
        local tr = r.tribute
        cells[1]:SetText(r.n); cells[1]:SetTextColor(C.faint[1], C.faint[2], C.faint[3])
        cells[2]:SetText(today and date("%H:%M", r.start) or date("%d/%m", r.start)); cells[2]:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
        cells[3]:SetText(dur(r.duration))
        local fast = tr and S.avg and r.duration <= S.avg
        local c3 = not tr and C.dim or fast and C.green or C.text
        cells[3]:SetTextColor(c3[1], c3[2], c3[3])
        cells[4]:SetText(tr and money((r.money or 0) + (r.lootValue or 0), true) or "-")
        cells[5]:SetText(tr and money(r.cost or 0, true) or "-"); cells[5]:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
        cells[6]:SetText(tr and money(r.net or 0, true) or "-"); cells[6]:SetTextColor(C.green[1], C.green[2], C.green[3])
        local d = r.deaths or 0
        cells[7]:SetText(d > 0 and d or "-"); local dc = d > 0 and C.red or C.faint; cells[7]:SetTextColor(dc[1], dc[2], dc[3])
        local best = r.items and r.items[1]
        if not tr then cells[8]:SetText(T("notTribute")); cells[8]:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
        elseif best then cells[8]:SetText(best.name or "?"); cells[8]:SetTextColor(qualityColor(best.q))
        else cells[8]:SetText("-"); cells[8]:SetTextColor(C.faint[1], C.faint[2], C.faint[3]) end
        row.sel:SetShown(r == selected); row.mark:SetShown(r == selected)
        row:Show()
      else row:Hide() end
    end
    emptyText:SetText(T("noRuns")); emptyText:SetShown(#listData == 0)
    legend:SetText(T("legend"))
    showDetail(selected)
  elseif Main:IsShown() and DB.page == "cons" then
    consHead:SetText(T("consTitle"))
    local total = 0
    for i, c in ipairs(CONS) do
      local r = consRows[i]
      if c.kind == "pet" then r:Hide() else
        local n = S.used[c.key] or 0
        local id = BAG.item[c.key] or (c.ids and c.ids[1])
        r.icon:SetTexture(itemIcon(id) or 134400)
        r.k:SetText(itemName(id) or c.title or c.names[1])
        r.n:SetText(T("times"):format(n))
        r.per:SetText(S.runs > 0 and (string.format("%.1f ", n / S.runs) .. T("consPer")) or "")
        local cost = price(id) * n; total = total + cost
        r.cost:SetText(money(cost, true))
        r:Show()
      end
    end
    consTotal:SetText(money(total, true))
  elseif Main:IsShown() and DB.page == "loot" then
    lootHead:SetText(T("lootTitle"))
    local L = {}
    for _, v in pairs(S.loot) do L[#L + 1] = v end
    table.sort(L, function(a, b) return a.value > b.value end)
    for i, r in ipairs(lootRows) do
      local it = L[i]
      if it then
        r.icon:SetTexture(it.icon or 134400); r.k:SetText(it.name or "?"); r.k:SetTextColor(qualityColor(it.q))
        r.n:SetText(T("times"):format(it.count)); r.v:SetText(money(it.value, true)); r.link = it.link; r:Show()
      else r:Hide() end
    end
  elseif Main:IsShown() and DB.page == "settings" then
    local text = { bar = T("setBar"), barAlways = T("setBarAlways"), small = T("setSmall"), check = T("setCheck"), remind = T("setRemind"), locked = T("setLock"), minimap = T("setMinimap"), barVertical = T("setVertical"), chat = T("setChat"), seaBtn = T("setSea") }
    for _, r in ipairs(toggles) do r.text:SetText(text[r.key]); r.on:SetShown(DB[r.key] and true or false); r.off:SetShown(not DB[r.key]) end
    slotHead:SetText(T("barSlots"))
    barStep(string.upper(T("barSize"))); checkStep(string.upper(T("checkSize")))
    for _, b in ipairs(slotBtns) do
      local c = b.cons
      local id = BAG.item[c.key] or (c.ids and c.ids[1])
      b.icon:SetTexture(c.kind == "pet" and 132161 or itemIcon(id) or (c.kind == "food" and 133984) or 134400)
      local off = slotHidden(c)
      b.icon:SetDesaturated(off and true or false); b.icon:SetAlpha(off and 0.35 or 1)
      b:SetEdge(off and { 0.18, 0.2, 0.24 } or { 0.55, 0.45, 0.18 })
    end
    langBtn.text:SetText(T("language"))
    checkBtn.text:SetText(T("btnCheck")); resetBtn.text:SetText(T("btnReset"))
    helpText:SetText(T("help"))
  end

  updateBar()
  updateSmall(S)
  mmb:SetShown(DB.minimap and true or false)
end

toggle(1, "bar"); toggle(2, "barAlways"); toggle(3, "small"); toggle(4, "check"); toggle(5, "remind"); toggle(6, "locked")
toggle(7, "minimap", function() placeMM() end)
toggle(8, "barVertical", function() setSecure() end)
toggle(9, "chat")
toggle(10, "seaBtn")

-- ---------------------------------------------------------------- events
local ev = CreateFrame("Frame")
local function on(e) pcall(ev.RegisterEvent, ev, e) end
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "PLAYER_MONEY", "CHAT_MSG_LOOT",
  "BAG_UPDATE_DELAYED", "PLAYER_DEAD", "UNIT_AURA", "UNIT_PET", "PLAYER_REGEN_ENABLED", "GOSSIP_SHOW", "ENCOUNTER_START", "ENCOUNTER_END",
  "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_SUCCEEDED", "CHAT_MSG_SYSTEM", "PLAYER_LOGOUT", "COMBAT_LOG_EVENT_UNFILTERED" }) do on(e) end

local lastMoney
ev:SetScript("OnEvent", function(_, e, a1, ...)
  if e == "ADDON_LOADED" and a1 == ADDON then
    TributeETADB = TributeETADB or {}
    DB = TributeETADB
    for k, v in pairs(defaults) do if DB[k] == nil then DB[k] = type(v) == "table" and {} or v end end
    DB.runs = DB.runs or {}
    RUN = DB.active
    buildPatterns()
    return
  end
  if not DB then return end
  if e == "PLAYER_LOGIN" then
    lastMoney = GetMoney()
    Bar:SetScale(DB.barScale or 1)   -- before placing: saved positions are in the window's own scale
    place(Bar, "bar", "TOP", UIParent, "TOP", 0, -110)
    Sea:SetSize(DB.seaSize or 44, DB.seaSize or 44)
    place(Sea, "sea", "TOP", UIParent, "TOP", 0, -170)
    place(Small, "small", "TOPRIGHT", UIParent, "TOPRIGHT", -220, -230)
    place(Main, "main", "CENTER", UIParent, "CENTER", 0, 40)
    placeMM()
    scanBags(); setSecure()
    C_Timer.After(2, checkZone)
    -- a heartbeat: units, timers on the bar and the small window
    C_Timer.NewTicker(1, function()
      if RUN and inDM() then RUN.last = now(); scanUnits()
      elseif RUN and RUN.out then
        local limit = (RUN.away or UnitIsDeadOrGhost("player")) and 1200 or 300
        if now() - RUN.out > limit then finishRun() end
      end
      if Bar:IsShown() or Small:IsShown() or Main:IsShown() then
        if Main:IsShown() and DB.page == "runs" and RUN then refreshAll() else updateBar(); updateSmall(stats()) end
      end
    end)
    refreshAll()
  elseif e == "PLAYER_ENTERING_WORLD" or e == "ZONE_CHANGED_NEW_AREA" or e == "ZONE_CHANGED" then
    C_Timer.After(1, checkZone)
  elseif e == "PLAYER_MONEY" then
    local m = GetMoney()
    if RUN and lastMoney then RUN.money = (RUN.money or 0) + (m - lastMoney) end
    lastMoney = m
  elseif e == "CHAT_MSG_LOOT" then
    onLoot(a1)
  elseif e == "BAG_UPDATE_DELAYED" then
    bagChanged(); setSecure(); updateBar()
  elseif e == "PLAYER_DEAD" then
    if RUN and now() - (RUN.lastDeath or 0) > 5 then RUN.deaths = (RUN.deaths or 0) + 1; RUN.lastDeath = now() end
  elseif e == "UNIT_AURA" and a1 == "player" and RUN and not RUN.kill and inDM() then
    for _, a in ipairs(auras()) do if a.name:find("Gordok", 1, true) then gordokDied(); break end end
    updateBar()
  elseif e == "UNIT_AURA" or e == "UNIT_PET" then
    if a1 == "player" or a1 == "pet" or e == "UNIT_PET" then updateBar() end
  elseif e == "PLAYER_REGEN_ENABLED" then
    setSecure()   -- buff states may have changed in combat: re-arm every slot
    updateBar()
  elseif e == "GOSSIP_SHOW" then
    if unitNpc("npc") == NPC.KROMCRUSH and RUN then RUN.krom = true; if Alert.krom then Alert.krom = nil; Alert:Hide() end end
  elseif e == "ENCOUNTER_START" then
    local name = select(1, ...)
    if type(plain(name)) == "string" and name:find("Gordok", 1, true) then gordokPulled() end
  elseif e == "ENCOUNTER_END" then
    local name, _, _, ok = ...
    if type(plain(name)) == "string" and name:find("Gordok", 1, true) and plain(ok) == 1 then gordokDied() end
  elseif e == "UNIT_SPELLCAST_START" or e == "UNIT_SPELLCAST_CHANNEL_START" or e == "UNIT_SPELLCAST_SUCCEEDED" then
    if RUN and not RUN.cho and type(a1) == "string" and a1 ~= "player" and a1 ~= "pet" then
      if unitNpc(a1) == NPC.CHORUSH then
        local spellID = plain(select(2, ...))
        local ok, name = pcall(function() return C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID) or (GetSpellInfo and GetSpellInfo(spellID)) end)
        setCho(classify(ok and plain(name) or nil))
      end
    end
  elseif e == "COMBAT_LOG_EVENT_UNFILTERED" then
    if not RUN or not CombatLogGetCurrentEventInfo then return end
    local ok, _, sub, _, srcGUID, _, _, _, dstGUID, _, _, _, _, spellName = pcall(CombatLogGetCurrentEventInfo)
    if not ok then return end
    sub, srcGUID, dstGUID, spellName = plain(sub), plain(srcGUID), plain(dstGUID), plain(spellName)
    DBG.cleu = DBG.cleu + 1
    noteZone(srcGUID); if RUN then noteZone(dstGUID) end
    if not RUN then return end
    if sub == "UNIT_DIED" and npcID(dstGUID) == NPC.GORDOK then gordokDied()
    elseif npcID(srcGUID) == NPC.CHORUSH and type(sub) == "string" and sub:find("SPELL_CAST") then setCho(classify(spellName))
    elseif (npcID(dstGUID) == NPC.GORDOK or npcID(srcGUID) == NPC.GORDOK) and sub and sub:find("DAMAGE") then gordokPulled() end
  elseif e == "CHAT_MSG_SYSTEM" then
    local msg = plain(a1)
    if type(msg) == "string" and INSTANCE_RESET_SUCCESS and msg:find((INSTANCE_RESET_SUCCESS:gsub("%%s", ".+")), 1) and RUN and not inDM() then finishRun() end
  elseif e == "PLAYER_LOGOUT" then
    if RUN then RUN.last = now(); DB.active = RUN end
  end
end)

-- ---------------------------------------------------------------- slash
SLASH_TRIBUTEETA1, SLASH_TRIBUTEETA2 = "/tribute", "/tributeeta"
SlashCmdList.TRIBUTEETA = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if msg == "" or msg == "stats" then Main:SetShown(not Main:IsShown())
  elseif msg == "settings" or msg == "config" then DB.page = "settings"; Main:Show(); refreshAll()
  elseif msg == "bar" then DB.bar = not DB.bar; if DB.bar then DB.barAlways = true end refreshAll()
  elseif msg == "small" then DB.small = not DB.small; refreshAll()
  elseif msg == "check" then CheckList:Open()
  elseif msg == "reset" then DB.pos = {}; place(Bar, "bar", "TOP", UIParent, "TOP", 0, -110); if not combat() then place(Sea, "sea", "TOP", UIParent, "TOP", 0, -170) end; place(Small, "small", "TOPRIGHT", UIParent, "TOPRIGHT", -220, -230); place(Main, "main", "CENTER", UIParent, "CENTER", 0, 40)
  elseif msg == "da" or msg == "en" then DB.lang = msg; refreshAll()
  elseif msg == "debug" then
    local ok, name, kind, _, _, _, _, _, id = pcall(GetInstanceInfo)
    say(("instance: %s / %s / %s   subzone: %s / %s"):format(tostring(name), tostring(kind), tostring(id), tostring(GetSubZoneText()), tostring(GetMinimapZoneText())))
    local okM, map = pcall(C_Map.GetBestMapForUnit, "player")
    say(("map: %s   inDM: %s   atEntrance: %s"):format(tostring(okM and map), tostring(inDM()), tostring(atEntrance())))
    local okG, g = pcall(UnitGUID, "target")
    say(("target GUID: %s   secret: %s   npc: %s   copy: %s"):format(tostring(plain(g)), tostring(okG and secret(g)), tostring(npcID(g)), tostring(zoneOf(g))))
    say(("combat log events seen: %d"):format(DBG.cleu))
    if RUN then say(("run %d: copy %s, gordok %s, deaths %d, out %s"):format(RUN.n, tostring(RUN.zone), RUN.kill and "dead" or "alive", RUN.deaths or 0, tostring(RUN.out))) else say("no run going") end
  else say(T("help")) end
end
