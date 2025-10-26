-- client/vehicle_rental_client.lua
-- Location de véhicules – version clean & robuste

local ESX = exports.es_extended:getSharedObject()

-- =============== ÉTAT ===============
local uiOpen = false
local currentRental = nil        -- { vehicleData = {...}, timeLeft = int, ... }
local previewCam = nil
local previewVeh = nil
local shopBlips = {}
local interactIds = {}
local playerBankBalance = 0

-- =============== HELPERS ===============

local function getVehicles()
  return Config.Vehicles
end

local function playUiSound(name)
  if not name or name == "" then return end
  PlaySoundFrontend(-1, name, "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
end

local function notify(msg)
  if ESX and ESX.ShowNotification then
    ESX.ShowNotification(msg)
  else
    BeginTextCommandThefeedPost("STRING")
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, true)
  end
  playUiSound(Config.Sounds.notification)
end

local function loadModel(model)
  local hash = GetHashKey(model)
  if not IsModelInCdimage(hash) then return false end
  RequestModel(hash)
  local tries = 0
  while not HasModelLoaded(hash) and tries < 200 do
    Wait(10)
    tries = tries + 1
  end
  return HasModelLoaded(hash)
end

local function unloadModel(model)
  local hash = GetHashKey(model)
  if HasModelLoaded(hash) then
    SetModelAsNoLongerNeeded(hash)
  end
end

-- =============== BLIPS ===============

local function addShopBlip(shop)
  local blip = AddBlipForCoord(shop.coords.x, shop.coords.y, shop.coords.z)
  SetBlipSprite(blip, shop.blip.sprite)
  SetBlipDisplay(blip, 4)
  SetBlipScale(blip, shop.blip.scale)
  SetBlipColour(blip, shop.blip.color)
  SetBlipAsShortRange(blip, true)

  BeginTextCommandSetBlipName("STRING")
  AddTextComponentString(shop.blip.label)
  EndTextCommandSetBlipName(blip)
  return blip
end

-- =============== CAMERA PREVIEW ===============

local function destroyPreviewCam()
  if previewCam then
    RenderScriptCams(false, true, 600, true, false)
    DestroyCam(previewCam, false)
    previewCam = nil
  end
end

local function createPreviewCam(entry, shopIndex)
  if previewCam then
    DestroyCam(previewCam, false)
    previewCam = nil
  end

  local camDef = Config:GetVehicleCamera(entry.model, shopIndex)
  previewCam = CreateCamWithParams(
    "DEFAULT_SCRIPTED_CAMERA",
    camDef.CamCoords.x, camDef.CamCoords.y, camDef.CamCoords.z,
    camDef.CamRot.x, camDef.CamRot.y, camDef.CamRot.z,
    camDef.Fov, false, 2
  )
  SetCamActive(previewCam, true)
  RenderScriptCams(true, true, 600, true, false)
end

-- =============== VÉHICULE PREVIEW (LOCAL) ===============

local function destroyPreviewVehicle()
  if previewVeh and DoesEntityExist(previewVeh) then
    DeleteEntity(previewVeh)
  end
  previewVeh = nil
end

local function createPreviewVehicle(model, spawnCoords, heading)
  destroyPreviewVehicle()

  if not loadModel(model) then
    notify("Erreur: Modèle de véhicule non trouvé")
    return
  end

  previewVeh = CreateVehicle(GetHashKey(model), spawnCoords.x, spawnCoords.y, spawnCoords.z, heading, false, true)
  if not previewVeh or previewVeh == 0 then
    unloadModel(model)
    notify("Erreur: Impossible de créer le véhicule de preview")
    return
  end

  SetEntityAsMissionEntity(previewVeh, true, true)
  SetVehicleOnGroundProperly(previewVeh)
  FreezeEntityPosition(previewVeh, true)
  SetEntityVisible(previewVeh, true, false)
  SetEntityCollision(previewVeh, false, false)
  SetEntityInvincible(previewVeh, true)
  SetVehicleDoorsLocked(previewVeh, 2)

  local netId = NetworkGetNetworkIdFromEntity(previewVeh)
  if netId ~= 0 then
    SetNetworkIdCanMigrate(netId, false)
    SetNetworkIdExistsOnAllMachines(netId, true)
  end

  unloadModel(model)
end

-- =============== UI / HUD ===============

local function openMenu()
  if uiOpen then return end
  uiOpen = true

  SetNuiFocus(true, true)
  DisplayRadar(false)
  DisplayHud(false)

  pcall(function() TriggerEvent("hud:hide") end)
  pcall(function() TriggerEvent("lyozz:Hud:StateStatus", false) end)
  pcall(function() TriggerEvent("zstatus:hide") end)
  pcall(function() TriggerEvent("zstatus:toggle", false) end)
  pcall(function() exports.zhud:toggle(false) end)
  pcall(function() exports.zstatus:toggle(false) end)
  pcall(function() exports.core_nui:SetHudVisible(false) end)

  -- masque agressif des composants HUD tant que le menu est ouvert
  CreateThread(function()
    while uiOpen do
      for i = 0, 22 do
        HideHudComponentThisFrame(i)
      end
      Wait(0)
    end
  end)

  -- Bank balance (server pousse aussi via event)
  TriggerServerEvent("vehicle-rental:getBankBalance")

  SendNUIMessage({
    action = "open",
    vehicles = getVehicles(),
    currentRental = currentRental,
    playerBankBalance = playerBankBalance
  })

  playUiSound(Config.Sounds.confirm)
end

local function closeMenu()
  if not uiOpen then return end
  uiOpen = false

  SetNuiFocus(false, false)
  DisplayRadar(true)
  DisplayHud(true)

  pcall(function() TriggerEvent("hud:show") end)
  pcall(function() TriggerEvent("lyozz:Hud:StateStatus", true) end)
  pcall(function() TriggerEvent("zstatus:show") end)
  pcall(function() TriggerEvent("zstatus:toggle", true) end)
  pcall(function() exports.zhud:toggle(true) end)
  pcall(function() exports.zstatus:toggle(true) end)
  pcall(function() exports.core_nui:SetHudVisible(true) end)

  SendNUIMessage({ action = "close" })
  destroyPreviewCam()
  destroyPreviewVehicle()
end

-- =============== INTERACTIONS ===============

-- Événement pour gérer l'ouverture du menu de location
RegisterNetEvent('nv_location:openMenu')
AddEventHandler('nv_location:openMenu', function()
  if currentRental then
    notify("Vous avez déjà une location en cours")
  else
    openMenu()
  end
end)

local function buildInteractions()
  print("[nv_location] buildInteractions: nettoyage des anciens points (" .. tostring(#interactIds) .. ")")
  for _, id in ipairs(interactIds) do
    exports.nv_interact:removeInteractionPoint(id)
  end
  interactIds = {}

  local count = 0
  for _, shop in pairs(Config.RentalShops) do
    print(("[nv_location] création point -> ped=%s coords=(%.3f, %.3f, %.3f) heading=%.1f dist=%s"):format(
      tostring(shop.ped.model), shop.ped.coords.x, shop.ped.coords.y, shop.ped.coords.z, shop.ped.heading, tostring(Config.InteractionDistance or 2.0)
    ))
    local id = exports.nv_interact:addInteractionPoint({
      ped = shop.ped.model,
      scenario = shop.ped.scenario or "WORLD_HUMAN_COP_IDLES",
      heading = shop.ped.heading,
      coords = shop.ped.coords,
      dist = Config.InteractionDistance or 2.0,
      key = "E",
      message = "LOCATION",
      icon = "fa-car",
      onPressEvent = 'nv_location:openMenu',  -- Événement au lieu de fonction
      eventArgs = {}                           -- Pas d'arguments nécessaires
    })
    count = count + 1
    print("[nv_location] point créé id=" .. tostring(id))
    table.insert(interactIds, id)
  end
  print("[nv_location] total points créés=" .. tostring(count))
end

local function rebuildInteractions()
  for _, id in ipairs(interactIds) do
    exports.nv_interact:removeInteractionPoint(id)
  end
  interactIds = {}
  buildInteractions()
end

-- =============== BLIPS INIT ===============

CreateThread(function()
  for _, shop in pairs(Config.RentalShops) do
    local blip = addShopBlip(shop)
    table.insert(shopBlips, blip)
  end
  buildInteractions()
end)

-- =============== TIMER LOCATION ===============

local function startRentalTimer()
  if not currentRental then return end
  CreateThread(function()
    while currentRental do
      Wait(1000)
      if not currentRental then break end
      currentRental.timeLeft = (currentRental.timeLeft or 0) - 1

      if currentRental.timeLeft <= 0 then
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if veh ~= 0 then DeleteEntity(veh) end
        TriggerServerEvent("vehicle-rental:endRental")
        notify("Location terminée")
        break
      elseif uiOpen then
        SendNUIMessage({ action = "updateTimer", timeLeft = currentRental.timeLeft })
      end
    end
  end)
end

-- =============== EVENTS (SERVER -> CLIENT) ===============

RegisterNetEvent("vehicle-rental:startRental", function(data)
  currentRental = data
  startRentalTimer()

  local name = (data.vehicleData and data.vehicleData.name) or "Véhicule"
  notify(("Location: %s | %d min"):format(name, math.floor((data.timeLeft or 0)/60)))

  rebuildInteractions()
end)

RegisterNetEvent("vehicle-rental:endRental", function()
  if not currentRental then return end

  notify("Location terminée")

  local ped = PlayerPedId()
  local veh = GetVehiclePedIsIn(ped, false)
  if veh ~= 0 then DeleteEntity(veh) end

  currentRental = nil

  if uiOpen then
    SendNUIMessage({ action = "updateRental", rental = nil })
  end

  rebuildInteractions()
end)

RegisterNetEvent("vehicle-rental:spawnVehicle", function(veh, coords, heading, plate)
  if not loadModel(veh.model) then
    notify("Erreur: Modèle de véhicule non trouvé")
    return
  end

  local ent = CreateVehicle(GetHashKey(veh.model), coords.x, coords.y, coords.z, heading, true, false)
  if not ent or ent == 0 then
    notify("Erreur: Impossible de créer le véhicule")
    unloadModel(veh.model)
    return
  end

  SetEntityAsMissionEntity(ent, true, true)
  SetVehicleOnGroundProperly(ent)
  if plate then SetVehicleNumberPlateText(ent, plate) end

  -- Nettoyage du preview/cam avant de placer le joueur
  destroyPreviewVehicle()
  destroyPreviewCam()

  Wait(200)
  TaskWarpPedIntoVehicle(PlayerPedId(), ent, -1)
  unloadModel(veh.model)
  notify("Véhicule prêt à l'emploi")
end)

RegisterNetEvent("vehicle-rental:updateBankBalance", function(balance)
  playerBankBalance = balance
  if uiOpen then
    SendNUIMessage({ action = "updateBankBalance", balance = balance })
  end
end)

-- =============== NUI CALLBACKS ===============

RegisterNUICallback("close", function(_, cb)
  closeMenu()
  cb({})
end)

RegisterNUICallback("previewVehicle", function(data, cb)
  local p = GetEntityCoords(PlayerPedId())
  for idx, shop in pairs(Config.RentalShops) do
    if #(p - shop.ped.coords) < 10.0 then
      createPreviewVehicle(data.model, shop.spawnPoint, shop.spawnHeading)
      createPreviewCam(data.vehicleData or data, idx)
      break
    end
  end
  playUiSound(Config.Sounds.confirm)
  cb({})
end)

RegisterNUICallback("rentVehicle", function(data, cb)
  closeMenu()
  TriggerServerEvent("vehicle-rental:requestRental", { vehicle = data.vehicle })
  playUiSound(Config.Sounds.confirm)
  cb({})
end)

RegisterNUICallback("returnVehicle", function(_, cb)
  TriggerServerEvent("vehicle-rental:returnVehicle")
  closeMenu()
  playUiSound(Config.Sounds.confirm)
  cb({})
end)

RegisterNUICallback("playSound", function(data, cb)
  playUiSound(data.sound)
  cb({})
end)

-- =============== CLEANUP ===============

AddEventHandler("onResourceStop", function(resName)
  if resName ~= GetCurrentResourceName() then return end

  -- UI/HUD
  closeMenu()

  -- Cam & preview
  destroyPreviewCam()
  destroyPreviewVehicle()

  -- Interactions
  for _, id in ipairs(interactIds or {}) do
    exports.nv_interact:removeInteractionPoint(id)
  end
  interactIds = {}

  -- Blips
  for _, b in ipairs(shopBlips or {}) do
    if DoesBlipExist(b) then RemoveBlip(b) end
  end
  shopBlips = {}
end)
