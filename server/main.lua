-- server/vehicle_rental_server.lua
-- Location de véhicules – version clean & robuste (ESX)

local ESX = exports.es_extended:getSharedObject()

-- =====================================================================
-- ÉTAT SERVEUR
-- =====================================================================

-- rentalsByPlayer[playerId] = {
--   playerId     = number,
--   vehicleData  = { model = string, price = number, name = string, ... },
--   plate        = string,
--   totalPrice   = number,
--   timeLeft     = number (sec),
--   startTime    = os.time(),
--   endTime      = os.time() + timeLeft,
--   spawnCoords  = vector3,
--   spawnHeading = number
-- }
local rentalsByPlayer = {}

-- Index inverse pour retrouver une location depuis une plaque (optionnel)
local rentalsByPlate = {}

-- =====================================================================
-- HELPERS
-- =====================================================================

local function generatePlate()
  local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
  local p = {}
  for i = 1, 8 do
    local idx = math.random(1, #chars)
    p[#p + 1] = chars:sub(idx, idx)
  end
  return table.concat(p)
end

local function getVehicleConfigByModel(model)
  for _, v in pairs(Config.Vehicles) do
    if v.model == model then
      return v
    end
  end
  return nil
end

local function hasActiveRental(playerId)
  return rentalsByPlayer[playerId] ~= nil
end

local function getRental(playerId)
  return rentalsByPlayer[playerId]
end

local function getBankBalance(playerId)
  local xPlayer = ESX.GetPlayerFromId(playerId)
  if not xPlayer then return 0 end
  local acc = xPlayer.getAccount("bank")
  return acc and (acc.money or 0) or 0
end

local function endRentalFor(playerId)
  local rental = rentalsByPlayer[playerId]
  if rental then
    rentalsByPlate[rental.plate] = nil
    rentalsByPlayer[playerId] = nil
  end
end

-- =====================================================================
-- EVENTS CLIENT -> SERVEUR
-- =====================================================================

RegisterServerEvent("vehicle-rental:requestRental")
AddEventHandler("vehicle-rental:requestRental", function(payload)
  local src = source
  local xPlayer = ESX.GetPlayerFromId(src)
  if not xPlayer then return end

  if hasActiveRental(src) then
    TriggerClientEvent("esx:showNotification", src, "Vous avez déjà une location en cours")
    return
  end

  if not payload or not payload.vehicle then return end
  local selected = payload.vehicle
  local vehCfg = getVehicleConfigByModel(selected.model)
  if not vehCfg then
    TriggerClientEvent("esx:showNotification", src, "Véhicule indisponible")
    return
  end

  local price = tonumber(vehCfg.price or 0) or 0
  local bank = getBankBalance(src)
  if price > bank then
    TriggerClientEvent("esx:showNotification", src, "Fonds insuffisants en banque")
    return
  end

  -- Débit
  xPlayer.removeAccountMoney("bank", price)

  -- Plaque unique
  local plate = generatePlate()
  while rentalsByPlate[plate] do
    plate = generatePlate()
  end

  -- Point de spawn : on prend le premier shop (ou adapte selon ta logique)
  local shop = Config.RentalShops[1]
  if not shop then
    xPlayer.addAccountMoney("bank", price)
    TriggerClientEvent("esx:showNotification", src, "Aucun point de location configuré")
    return
  end

  local timeSec = (Config.RentalTime and Config.RentalTime.time or 10) * 60
  local now = os.time()

  local rental = {
    playerId     = src,
    vehicleData  = vehCfg,
    plate        = plate,
    totalPrice   = price,
    timeLeft     = timeSec,
    startTime    = now,
    endTime      = now + timeSec,
    spawnCoords  = shop.spawnPoint,
    spawnHeading = shop.spawnHeading
  }

  rentalsByPlayer[src] = rental
  rentalsByPlate[plate] = rental

  -- Spawn côté client puis démarrer le timer côté client aussi
  TriggerClientEvent("vehicle-rental:spawnVehicle", src, vehCfg, shop.spawnPoint, shop.spawnHeading, plate)
  TriggerClientEvent("vehicle-rental:startRental", src, rental)

  -- Feedback banque
  TriggerClientEvent("vehicle-rental:updateBankBalance", src, getBankBalance(src))
  TriggerClientEvent("esx:showNotification", src, "Véhicule en cours de préparation...")
end)

RegisterServerEvent("vehicle-rental:endRental")
AddEventHandler("vehicle-rental:endRental", function()
  local src = source
  local rental = getRental(src)
  if rental then
    endRentalFor(src)
    TriggerClientEvent("vehicle-rental:endRental", src)
  end
end)

-- Restitution avec remboursement partiel selon temps restant (50% prorata)
RegisterServerEvent("vehicle-rental:returnVehicle")
AddEventHandler("vehicle-rental:returnVehicle", function()
  local src = source
  local xPlayer = ESX.GetPlayerFromId(src)
  local rental = getRental(src)
  if not xPlayer or not rental then return end

  local now       = os.time()
  local elapsed   = now - rental.startTime
  local full      = rental.endTime - rental.startTime
  local ratioLeft = math.max(0, (full - elapsed) / full)

  -- Remboursement : 50% du prix restant
  local refund = math.floor((rental.totalPrice or 0) * ratioLeft * 0.5)
  if refund > 0 then
    xPlayer.addAccountMoney("bank", refund)
  end

  endRentalFor(src)
  TriggerClientEvent("vehicle-rental:endRental", src)
end)

-- Solde banque à l’ouverture du menu
RegisterServerEvent("vehicle-rental:getBankBalance")
AddEventHandler("vehicle-rental:getBankBalance", function()
  local src = source
  TriggerClientEvent("vehicle-rental:updateBankBalance", src, getBankBalance(src))
end)

-- =====================================================================
-- SYNC RECONNEXION / DÉCONNEXION
-- =====================================================================

AddEventHandler("esx:playerLoaded", function(playerId, xPlayer)
  local rental = getRental(playerId)
  if rental then
    local now = os.time()
    if now > rental.endTime then
      endRentalFor(playerId)
    else
      rental.timeLeft = rental.endTime - now
      TriggerClientEvent("vehicle-rental:startRental", playerId, rental)
    end
  end
end)

AddEventHandler("esx:playerDropped", function(playerId, reason)
  local rental = getRental(playerId)
  if rental then
    -- On garde l’état en mémoire pour la reconnexion (rien à faire)
  end
end)

-- =====================================================================
-- THREAD D’EXPIRATION & WARNINGS
-- =====================================================================

CreateThread(function()
  while true do
    Wait(60000) -- 1 min

    local now = os.time()
    local toRemove = {}

    for playerId, rental in pairs(rentalsByPlayer) do
      if now >= rental.endTime then
        -- Fin de location
        TriggerClientEvent("vehicle-rental:endRental", playerId)
        table.insert(toRemove, playerId)
      else
        local remaining = rental.endTime - now
        -- Warn 10 min
        if remaining <= 600 and not rental.warning10min then
          rental.warning10min = true
          TriggerClientEvent("esx:showNotification", playerId, "Il vous reste 10 minutes de location")
        end
        -- Warn 5 min
        if remaining <= 300 and not rental.warning5min then
          rental.warning5min = true
          TriggerClientEvent("esx:showNotification", playerId, "Il vous reste 5 minutes de location")
        end
      end
    end

    for _, pid in ipairs(toRemove) do
      endRentalFor(pid)
    end
  end
end)

-- =====================================================================
-- CLEANUP
-- =====================================================================

AddEventHandler("onResourceStop", function(resName)
  if resName ~= GetCurrentResourceName() then return end
  -- On efface juste l’état côté serveur ; les entités client sont supprimées par l’event côté client.
  for playerId, rental in pairs(rentalsByPlayer) do
    rentalsByPlate[rental.plate] = nil
  end
  rentalsByPlayer = {}
end)
